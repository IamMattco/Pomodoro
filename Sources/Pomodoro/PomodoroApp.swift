import SwiftUI
import AppKit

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
            // Tekst widoczny w górnym pasku, np. "🍅 24:13"
            Text("\(timer.isRunning ? timer.phase.emoji : "⏸") \(timer.timeString)")
                .monospacedDigit()
        }
        .menuBarExtraStyle(.window)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Brak ikony w Docku – aplikacja żyje tylko w pasku menu
        NSApp.setActivationPolicy(.accessory)
    }

    func applicationWillTerminate(_ notification: Notification) {
        StatsStore.shared.save()
    }
}
