import SwiftUI
import AppKit
import UserNotifications

/// Durations and preferences, kept in UserDefaults.
final class AppSettings: ObservableObject {
    static let shared = AppSettings()

    static let focusChoices = [15, 20, 25, 30, 45, 50, 60]
    static let shortBreakChoices = [3, 5, 10]
    static let longBreakChoices = [10, 15, 20, 30]
    /// 0 = no long break
    static let longBreakEveryChoices = [0, 2, 3, 4, 5, 6]

    private let defaults = UserDefaults.standard

    @Published var focusMinutes: Int { didSet { store(focusMinutes, "focusMinutes") } }
    @Published var shortBreakMinutes: Int { didSet { store(shortBreakMinutes, "shortBreakMinutes") } }
    @Published var longBreakMinutes: Int { didSet { store(longBreakMinutes, "longBreakMinutes") } }
    @Published var longBreakEvery: Int { didSet { store(longBreakEvery, "longBreakEvery") } }
    @Published var notifications: Bool {
        didSet {
            defaults.set(notifications, forKey: "notifications")
            if notifications { Notifier.requestPermission() }
        }
    }

    private init() {
        let d = UserDefaults.standard
        d.register(defaults: ["focusMinutes": 25, "shortBreakMinutes": 5, "longBreakMinutes": 15,
                              "longBreakEvery": 4, "notifications": true])
        focusMinutes = d.integer(forKey: "focusMinutes")
        shortBreakMinutes = d.integer(forKey: "shortBreakMinutes")
        longBreakMinutes = d.integer(forKey: "longBreakMinutes")
        longBreakEvery = d.integer(forKey: "longBreakEvery")
        notifications = d.bool(forKey: "notifications")
    }

    private func store(_ value: Int, _ key: String) {
        defaults.set(value, forKey: key)
        PomodoroTimer.shared.durationsChanged()
    }
}

/// Banner at the end of each phase (sound stays as before).
enum Notifier {
    /// UNUserNotificationCenter needs an .app bundle; `swift run` has none and would crash
    static var available: Bool { Bundle.main.bundleIdentifier != nil && Bundle.main.bundlePath.hasSuffix(".app") }

    static func requestPermission() {
        guard available else { return }
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    static func phaseStarted(_ phase: Phase) {
        guard available, AppSettings.shared.notifications else { return }
        let content = UNMutableNotificationContent()
        content.title = "\(phase.emoji) \(phase.title)"
        content.body = phase == .focus ? L10n.focusBody(phase.minutes) : L10n.breakBody(phase.minutes)
        // The app plays its own sound, so the banner stays silent
        let request = UNNotificationRequest(identifier: "phase", content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }
}

/// Gear menu in the footer
struct SettingsMenu: View {
    @EnvironmentObject var stats: StatsStore
    @ObservedObject var settings = AppSettings.shared

    private var iCloudBinding: Binding<Bool> {
        Binding(get: { stats.location == .iCloud },
                set: { stats.setLocation($0 ? .iCloud : .local) })
    }

    var body: some View {
        Menu {
            Picker(L10n.focus, selection: $settings.focusMinutes) {
                ForEach(AppSettings.focusChoices, id: \.self) { Text("\($0) min").tag($0) }
            }
            Picker(L10n.rest, selection: $settings.shortBreakMinutes) {
                ForEach(AppSettings.shortBreakChoices, id: \.self) { Text("\($0) min").tag($0) }
            }
            Picker(L10n.longRest, selection: $settings.longBreakMinutes) {
                ForEach(AppSettings.longBreakChoices, id: \.self) { Text("\($0) min").tag($0) }
            }
            Picker(L10n.longBreakEvery, selection: $settings.longBreakEvery) {
                ForEach(AppSettings.longBreakEveryChoices, id: \.self) {
                    Text($0 == 0 ? L10n.never : L10n.everySessions($0)).tag($0)
                }
            }
            Divider()
            Toggle(L10n.notifications, isOn: $settings.notifications)
                .disabled(!Notifier.available)
            Toggle(L10n.syncICloud, isOn: iCloudBinding)
                .disabled(!StatsStore.iCloudAvailable)
            Button(L10n.showInFinder) {
                NSWorkspace.shared.activateFileViewerSelecting([stats.fileURL])
            }
        } label: {
            Image(systemName: "gearshape")
                .font(.system(size: 12, weight: .semibold))
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .fixedSize()
        .foregroundStyle(Color.white.opacity(0.55))
    }
}
