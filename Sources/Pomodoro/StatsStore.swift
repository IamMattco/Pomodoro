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

/// Stores focus seconds per day ("yyyy-MM-dd") in UserDefaults.
final class StatsStore: ObservableObject {
    static let shared = StatsStore()

    @Published private(set) var seconds: [String: Double] = [:]

    private let key = "focusSecondsByDay"
    private var unsaved: Double = 0

    private static let fmt: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    /// Number of completed focus sessions per day
    @Published private(set) var sessions: [String: Int] = [:]
    private let sessionsKey = "sessionsByDay"

    private init() {
        seconds = UserDefaults.standard.dictionary(forKey: key) as? [String: Double] ?? [:]
        sessions = UserDefaults.standard.dictionary(forKey: sessionsKey) as? [String: Int] ?? [:]
    }

    func addSession(at date: Date = Date()) {
        sessions[Self.fmt.string(from: date), default: 0] += 1
        UserDefaults.standard.set(sessions, forKey: sessionsKey)
    }

    var sessionsToday: Int { sessions[Self.fmt.string(from: Date())] ?? 0 }

    func add(_ s: Double, at date: Date = Date()) {
        seconds[Self.fmt.string(from: date), default: 0] += s
        unsaved += s
        if unsaved >= 15 { save() }
    }

    func save() {
        UserDefaults.standard.set(seconds, forKey: key)
        unsaved = 0
    }

    // MARK: - Totals

    func total(on date: Date) -> Double { seconds[Self.fmt.string(from: date)] ?? 0 }

    var today: Double { total(on: Date()) }

    var thisYear: Double {
        let y = Calendar.app.component(.year, from: Date())
        return seconds.filter { $0.key.hasPrefix("\(y)-") }.values.reduce(0, +)
    }

    // MARK: - Chart data

    /// Monday to Friday of the current week, in minutes
    func weekBars(now: Date = Date()) -> [BarItem] {
        let cal = Calendar.app
        let start = cal.dateInterval(of: .weekOfYear, for: now)!.start
        // shortStandaloneWeekdaySymbols starts on Sunday, so Mon–Fri is 1...5
        let names = cal.shortStandaloneWeekdaySymbols[1...5].map(Calendar.label)
        return (0..<5).map { i in
            let d = cal.date(byAdding: .day, value: i, to: start)!
            return BarItem(id: names[i], value: total(on: d) / 60,
                           highlight: cal.isDate(d, inSameDayAs: now))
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
