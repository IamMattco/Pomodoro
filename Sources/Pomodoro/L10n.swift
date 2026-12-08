import Foundation

/// UI strings in English and Polish, picked from the system language.
/// Kept in code on purpose: SwiftPM resource bundles need extra steps in a
/// hand-made .app, and this way `swift run` and `build-app.sh` behave the same.
/// To add a language: add a case to `Lang` and an argument to `t`.
enum L10n {
    enum Lang: String { case en, pl }

    /// First preferred system language we support, English otherwise
    static let lang: Lang = Locale.preferredLanguages
        .lazy
        .compactMap { Lang(rawValue: String($0.prefix(2))) }
        .first ?? .en

    /// Locale for day and month names, matching the UI language
    static let locale = Locale(identifier: lang.rawValue)

    private static func t(_ en: String, _ pl: String) -> String {
        switch lang {
        case .en: return en
        case .pl: return pl
        }
    }

    static var focus: String { t("Focus", "Skupienie") }
    static var rest: String { t("Break", "Przerwa") }
    static var remaining: String { t("Remaining", "Pozostało") }
    static var paused: String { t("Paused", "Wstrzymano") }
    static var today: String { t("Today", "Dziś") }
    static var sessionsToday: String { t("Sessions today", "Sesje dziś") }
    static var thisYear: String { t("This year", "W tym roku") }
    static var quit: String { t("Quit", "Zakończ") }
    static var yourFocus: String { t("Your focus", "Twoje skupienie") }
    static var period: String { t("Period", "Okres") }
    static var workWeek: String { t("Mon–Fri", "Pn–Pt") }
    static var month: String { t("Month", "Miesiąc") }
    static var year: String { t("Year", "Rok") }
}
