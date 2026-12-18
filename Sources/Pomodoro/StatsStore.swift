import Foundation

extension Calendar {
    static let app: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.locale = L10n.locale
        c.firstWeekday = 2 // week starts on Monday (Mon–Fri chart regardless of region)
        c.minimumDaysInFirstWeek = 4
        return c
    }()

    /// "pon." → "Pon", "Jan" → "Jan"
    static func label(_ symbol: String) -> String {
        let s = symbol.trimmingCharacters(in: CharacterSet(charactersIn: "."))
        return s.prefix(1).uppercased(with: L10n.locale) + s.dropFirst()
    }
}

struct BarItem: Identifiable {
    let id: String      // X axis label
    let value: Double   // minutes or hours
    let highlight: Bool // current day / month
}

enum StorageLocation: String {
    case local, iCloud
}

/// Focus time and sessions of one Mac, per day ("yyyy-MM-dd").
struct DeviceStats: Codable, Equatable {
    var name: String
    var seconds: [String: Double] = [:]
    var sessions: [String: Int] = [:]
    var updated: Date = .distantPast
}

/// The whole stats.json: every Mac has its own entry and writes only that one,
/// so two Macs counting at the same time never overwrite or double-count each other.
struct StatsFile: Codable, Equatable {
    var version = 1
    var devices: [String: DeviceStats] = [:]

    /// For every Mac keeps the newer entry
    static func merge(_ a: StatsFile, _ b: StatsFile) -> StatsFile {
        var result = a
        for (id, remote) in b.devices {
            if let local = result.devices[id], local.updated >= remote.updated { continue }
            result.devices[id] = remote
        }
        return result
    }
}

/// Stats saved to stats.json, either in ~/Library/Application Support/Pomodoro
/// or in iCloud Drive/Pomodoro so several Macs add up to one set of stats.
final class StatsStore: ObservableObject {
    static let shared = StatsStore()

    /// Sums over all Macs, used by tiles and charts
    @Published private(set) var seconds: [String: Double] = [:]
    @Published private(set) var sessions: [String: Int] = [:]
    @Published private(set) var location: StorageLocation
    @Published private(set) var deviceCount = 1
    private(set) var fileURL: URL

    private var file = StatsFile()
    private let deviceID: String
    private var unsaved: Double = 0
    private var lastModified: Date?
    private var watchTimer: Timer?

    static let fmt: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    // MARK: - Locations

    private static let locationKey = "storageLocation"
    private static let deviceKey = "deviceID"

    static let iCloudDrive = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Library/Mobile Documents/com~apple~CloudDocs", isDirectory: true)

    static var iCloudAvailable: Bool {
        FileManager.default.fileExists(atPath: iCloudDrive.path)
    }

    static func url(for location: StorageLocation) -> URL {
        let dir: URL
        switch location {
        case .local:
            dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
                .appendingPathComponent("Pomodoro", isDirectory: true)
        case .iCloud:
            dir = iCloudDrive.appendingPathComponent("Pomodoro", isDirectory: true)
        }
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("stats.json")
    }

    private init() {
        let defaults = UserDefaults.standard
        if let id = defaults.string(forKey: Self.deviceKey) {
            deviceID = id
        } else {
            deviceID = UUID().uuidString
            defaults.set(deviceID, forKey: Self.deviceKey)
        }

        let saved = StorageLocation(rawValue: defaults.string(forKey: Self.locationKey) ?? "")
        let start: StorageLocation = (saved == .iCloud && Self.iCloudAvailable) ? .iCloud : .local
        location = start
        fileURL = Self.url(for: start)
        if start == .iCloud { requestDownload() }

        file = Self.load(fileURL) ?? StatsFile()
        migrateFromUserDefaults()
        if file.devices[deviceID] == nil {
            file.devices[deviceID] = DeviceStats(name: Self.deviceName)
        }
        recompute()
        lastModified = modificationDate()
        startWatching()
    }

    private static var deviceName: String { Host.current().localizedName ?? "Mac" }

    /// Version 1.0 kept stats in UserDefaults: they become this Mac's entry, once
    private func migrateFromUserDefaults() {
        let defaults = UserDefaults.standard
        guard !defaults.bool(forKey: "migratedToFile") else { return }
        let oldSeconds = defaults.dictionary(forKey: "focusSecondsByDay") as? [String: Double] ?? [:]
        let oldSessions = defaults.dictionary(forKey: "sessionsByDay") as? [String: Int] ?? [:]
        if !oldSeconds.isEmpty || !oldSessions.isEmpty {
            var mine = file.devices[deviceID] ?? DeviceStats(name: Self.deviceName)
            mine.seconds.merge(oldSeconds, uniquingKeysWith: +)
            mine.sessions.merge(oldSessions, uniquingKeysWith: +)
            mine.updated = Date()
            file.devices[deviceID] = mine
            writeFile()
        }
        defaults.set(true, forKey: "migratedToFile")
    }

    /// Moves the stats to another place. Going to iCloud adds them to the other Macs' stats there.
    func setLocation(_ newLocation: StorageLocation) {
        guard newLocation != location else { return }
        if newLocation == .iCloud && !Self.iCloudAvailable { return }
        save()

        location = newLocation
        fileURL = Self.url(for: newLocation)
        UserDefaults.standard.set(newLocation.rawValue, forKey: Self.locationKey)
        if newLocation == .iCloud { requestDownload() }
        if let remote = Self.load(fileURL) { file = StatsFile.merge(file, remote) }
        recompute()
        writeFile()
    }

    // MARK: - Recording

    private var mine: DeviceStats {
        get { file.devices[deviceID] ?? DeviceStats(name: Self.deviceName) }
        set { file.devices[deviceID] = newValue }
    }

    func addSession(at date: Date = Date()) {
        let day = Self.fmt.string(from: date)
        mine.sessions[day, default: 0] += 1
        mine.updated = Date()
        sessions[day, default: 0] += 1
        save()
    }

    var sessionsToday: Int { sessions[Self.fmt.string(from: Date())] ?? 0 }

    func add(_ s: Double, at date: Date = Date()) {
        let day = Self.fmt.string(from: date)
        mine.seconds[day, default: 0] += s
        mine.updated = Date()
        seconds[day, default: 0] += s
        unsaved += s
        if unsaved >= 30 { save() }
    }

    func save() {
        unsaved = 0
        writeFile()
    }

    private func recompute() {
        var sec: [String: Double] = [:]
        var ses: [String: Int] = [:]
        for device in file.devices.values {
            sec.merge(device.seconds, uniquingKeysWith: +)
            ses.merge(device.sessions, uniquingKeysWith: +)
        }
        seconds = sec
        sessions = ses
        deviceCount = max(1, file.devices.values.filter { !$0.seconds.isEmpty || !$0.sessions.isEmpty }.count)
    }

    // MARK: - Files

    static func load(_ url: URL) -> StatsFile? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try? decoder.decode(StatsFile.self, from: data)
    }

    private func modificationDate() -> Date? {
        (try? FileManager.default.attributesOfItem(atPath: fileURL.path))?[.modificationDate] as? Date
    }

    /// iCloud may keep only a placeholder (.stats.json.icloud) until the file is downloaded
    private var isEvicted: Bool {
        let placeholder = fileURL.deletingLastPathComponent()
            .appendingPathComponent(".\(fileURL.lastPathComponent).icloud")
        return !FileManager.default.fileExists(atPath: fileURL.path)
            && FileManager.default.fileExists(atPath: placeholder.path)
    }

    private func requestDownload() {
        try? FileManager.default.startDownloadingUbiquitousItem(at: fileURL)
    }

    private func writeFile() {
        if location == .iCloud {
            // Never overwrite a file iCloud has not brought down yet: our numbers stay in memory until it does
            if isEvicted { requestDownload(); return }
            // Another Mac wrote in the meantime: take its entry before writing ours
            if let modified = modificationDate(), modified != lastModified, let remote = Self.load(fileURL) {
                file = StatsFile.merge(file, remote)
                recompute()
            }
        }
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        if let data = try? encoder.encode(file) {
            try? data.write(to: fileURL, options: .atomic)
            lastModified = modificationDate()
        }
    }

    // MARK: - Sync with other Macs

    private func startWatching() {
        let timer = Timer(timeInterval: 5, repeats: true) { [weak self] _ in self?.checkForExternalChanges() }
        RunLoop.main.add(timer, forMode: .common)
        watchTimer = timer
    }

    private func checkForExternalChanges() {
        guard location == .iCloud else { return }
        if isEvicted { requestDownload(); return }
        guard let modified = modificationDate(), modified != lastModified,
              let remote = Self.load(fileURL) else { return } // missing or half-synced: try again later
        lastModified = modified
        let merged = StatsFile.merge(file, remote)
        guard merged != file else { return }
        file = merged
        recompute()
    }

    // MARK: - Totals

    func total(on date: Date) -> Double { seconds[Self.fmt.string(from: date)] ?? 0 }
    private func hasData(on date: Date) -> Bool { total(on: date) > 0 }

    var today: Double { total(on: Date()) }

    var thisYear: Double {
        let y = Calendar.app.component(.year, from: Date())
        return seconds.filter { $0.key.hasPrefix("\(y)-") }.values.reduce(0, +)
    }

    // MARK: - Chart data

    /// Monday to Friday of the current week, in minutes. Saturday and Sunday join in
    /// when there was focus on them, so weekend work is not hidden.
    func weekBars(now: Date = Date()) -> [BarItem] {
        let cal = Calendar.app
        let start = cal.dateInterval(of: .weekOfYear, for: now)!.start
        // shortStandaloneWeekdaySymbols starts on Sunday: Mon–Sat is 1...6, Sunday is 0
        let symbols = cal.shortStandaloneWeekdaySymbols
        let names = (Array(symbols[1...6]) + [symbols[0]]).map(Calendar.label)
        let days = (0..<7).map { cal.date(byAdding: .day, value: $0, to: start)! }
        let shown = (0..<7).filter { $0 < 5 || hasData(on: days[$0]) }
        return shown.map { i in
            BarItem(id: names[i], value: total(on: days[i]) / 60,
                    highlight: cal.isDate(days[i], inSameDayAs: now))
        }
    }

    /// Every day of the current month, in minutes
    func monthBars(now: Date = Date()) -> [BarItem] {
        let cal = Calendar.app
        let start = cal.dateInterval(of: .month, for: now)!.start
        let days = cal.range(of: .day, in: .month, for: now)!
        return days.map { day in
            let d = cal.date(byAdding: .day, value: day - 1, to: start)!
            return BarItem(id: "\(day)", value: total(on: d) / 60,
                           highlight: cal.isDate(d, inSameDayAs: now))
        }
    }

    /// The 12 months of the current year, in hours
    func yearBars(now: Date = Date()) -> [BarItem] {
        let cal = Calendar.app
        let year = cal.component(.year, from: now)
        let currentMonth = cal.component(.month, from: now)
        var sums = Array(repeating: 0.0, count: 12)
        for (k, v) in seconds where k.hasPrefix("\(year)-") {
            if let m = Int(k.dropFirst(5).prefix(2)), (1...12).contains(m) {
                sums[m - 1] += v
            }
        }
        let names = cal.shortStandaloneMonthSymbols.map(Calendar.label)
        return (0..<12).map { i in
            BarItem(id: names[i], value: sums[i] / 3600, highlight: i + 1 == currentMonth)
        }
    }
}

/// "2 h 15 min" / "45 min"
func formatDuration(_ seconds: Double) -> String {
    let minutes = Int(seconds / 60)
    let h = minutes / 60, m = minutes % 60
    return h > 0 ? "\(h) h \(m) min" : "\(m) min"
}
