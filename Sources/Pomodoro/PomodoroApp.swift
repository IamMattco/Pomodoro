import SwiftUI
import AppKit
import UserNotifications

@main
struct PomodoroApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var timer = PomodoroTimer.shared
    @StateObject private var stats = StatsStore.shared

    var body: some Scene {
        MenuBarExtra {
            ContentView()
                .environmentObject(timer)
                .environmentObject(stats)
        } label: {
            // Text shown in the menu bar, e.g. "🍅 24:13"
            Text("\(timer.isRunning ? timer.phase.emoji : "⏸") \(timer.timeString)")
                .monospacedDigit()
        }
        .menuBarExtraStyle(.window)

        Window("Pomodoro", id: MainWindow.id) {
            ContentView(isWindow: true)
                .environmentObject(timer)
                .environmentObject(stats)
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 880, height: 600)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate, UNUserNotificationCenterDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        // No Dock icon: the app lives only in the menu bar
        NSApp.setActivationPolicy(.accessory)
        if Notifier.available {
            UNUserNotificationCenter.current().delegate = self
            if AppSettings.shared.notifications { Notifier.requestPermission() }
        }
    }

    /// Show the banner even while the panel is open
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner])
    }

    func applicationWillTerminate(_ notification: Notification) {
        StatsStore.shared.save()
    }
}
