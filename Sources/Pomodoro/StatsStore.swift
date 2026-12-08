import Foundation

extension Calendar {
    static let pl: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.locale = Locale(identifier: "pl_PL")
        c.firstWeekday = 2 // tydzień od poniedziałku
        c.minimumDaysInFirstWeek = 4
        return c
    }()
}

struct BarItem: Identifiable {
    let id: String      // etykieta na osi X
    let value: Double   // minuty albo godziny
    let highlight: Bool // bieżący dzień / miesiąc
}

/// Przechowuje sekundy skupienia per dzień ("yyyy-MM-dd") w UserDefaults.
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

    /// Liczba ukończonych sesji skupienia per dzień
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

    // MARK: - Sumy

    func total(on date: Date) -> Double { seconds[Self.fmt.string(from: date)] ?? 0 }

    var today: Double { total(on: Date()) }

    var thisYear: Double {
        let y = Calendar.pl.component(.year, from: Date())
        return seconds.filter { $0.key.hasPrefix("\(y)-") }.values.reduce(0, +)
    }

    // MARK: - Dane do wykresów

    /// Poniedziałek–piątek bieżącego tygodnia, w minutach
    func weekBars(now: Date = Date()) -> [BarItem] {
        let cal = Calendar.pl
        let start = cal.dateInterval(of: .weekOfYear, for: now)!.start
        let names = ["Pn", "Wt", "Śr", "Cz", "Pt"]
        return (0..<5).map { i in
            let d = cal.date(byAdding: .day, value: i, to: start)!
            return BarItem(id: names[i], value: total(on: d) / 60,
                           highlight: cal.isDate(d, inSameDayAs: now))
        }
    }

    /// Każdy dzień bieżącego miesiąca, w minutach
    func monthBars(now: Date = Date()) -> [BarItem] {
        let cal = Calendar.pl
        let start = cal.dateInterval(of: .month, for: now)!.start
        let days = cal.range(of: .day, in: .month, for: now)!
        return days.map { day in
            let d = cal.date(byAdding: .day, value: day - 1, to: start)!
            return BarItem(id: "\(day)", value: total(on: d) / 60,
                           highlight: cal.isDate(d, inSameDayAs: now))
        }
    }

    /// 12 miesięcy bieżącego roku, w godzinach
    func yearBars(now: Date = Date()) -> [BarItem] {
        let cal = Calendar.pl
        let year = cal.component(.year, from: now)
        let currentMonth = cal.component(.month, from: now)
        var sums = Array(repeating: 0.0, count: 12)
        for (k, v) in seconds where k.hasPrefix("\(year)-") {
            if let m = Int(k.dropFirst(5).prefix(2)), (1...12).contains(m) {
                sums[m - 1] += v
            }
        }
        let names = ["Sty", "Lut", "Mar", "Kwi", "Maj", "Cze",
                     "Lip", "Sie", "Wrz", "Paź", "Lis", "Gru"]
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
