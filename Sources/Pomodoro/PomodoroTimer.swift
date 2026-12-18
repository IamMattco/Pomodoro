import Foundation
import AppKit
import SwiftUI

enum Phase {
    case focus, rest, longRest

    /// Set in the gear menu (AppSettings)
    var minutes: Int {
        let s = AppSettings.shared
        switch self {
        case .focus: return s.focusMinutes
        case .rest: return s.shortBreakMinutes
        case .longRest: return s.longBreakMinutes
        }
    }
    var duration: TimeInterval { TimeInterval(minutes * 60) }
    var title: String {
        switch self {
        case .focus: return L10n.focus
        case .rest: return L10n.rest
        case .longRest: return L10n.longRest
        }
    }
    var emoji: String {
        switch self {
        case .focus: return "🍅"
        case .rest: return "☕️"
        case .longRest: return "🌴"
        }
    }
    var colors: [Color] {
        self == .focus
            ? [Color(red: 1.0, green: 0.55, blue: 0.25),   // orange
               Color(red: 1.0, green: 0.25, blue: 0.45),   // raspberry
               Color(red: 0.80, green: 0.25, blue: 0.95)]  // violet
            : [Color(red: 0.35, green: 0.95, blue: 0.75),  // mint
               Color(red: 0.10, green: 0.75, blue: 0.80),  // teal
               Color(red: 0.30, green: 0.55, blue: 1.0)]   // sky blue
    }
}

final class PomodoroTimer: ObservableObject {
    static let shared = PomodoroTimer()

    @Published private(set) var phase: Phase = .focus
    @Published private(set) var remaining: TimeInterval = Phase.focus.duration
    @Published private(set) var isRunning = false
    /// Length of the current phase, fixed when it starts (settings changed mid-phase apply to the next one)
    @Published private(set) var phaseLength: TimeInterval = Phase.focus.duration
    /// Focus sessions finished since the last long break
    private var sessionsInCycle = 0

    private var endDate: Date?
    private var lastTick = Date()
    private var ticker: Timer?
    private let stats = StatsStore.shared

    private init() {
        let t = Timer(timeInterval: 1, repeats: true) { [weak self] _ in self?.tick() }
        RunLoop.main.add(t, forMode: .common) // keeps ticking while the menu is open
        ticker = t
        start() // starts right away when the app launches
    }

    var progress: Double { 1 - remaining / phaseLength }

    /// Next break: long after every N finished sessions (when enabled), short otherwise
    private var nextBreak: Phase {
        let every = AppSettings.shared.longBreakEvery
        return every > 0 && sessionsInCycle > 0 && sessionsInCycle % every == 0 ? .longRest : .rest
    }

    /// New durations from the gear menu: a phase that has not started yet takes them at once
    func durationsChanged() {
        guard !isRunning, remaining == phaseLength else { return }
        phaseLength = phase.duration
        remaining = phaseLength
    }

    var timeString: String {
        let total = Int(remaining.rounded(.up))
        return String(format: "%02d:%02d", total / 60, total % 60)
    }

    // MARK: - Controls

    func start() {
        guard !isRunning else { return }
        endDate = Date().addingTimeInterval(remaining)
        lastTick = Date()
        isRunning = true
    }

    func pause() {
        guard isRunning else { return }
        tick()
        if let end = endDate { remaining = max(0, end.timeIntervalSinceNow) }
        endDate = nil
        isRunning = false
        stats.save()
    }

    func toggle() { isRunning ? pause() : start() }

    func skip() { switchPhase(to: phase == .focus ? nextBreak : .focus, playSound: false) }

    func reset() {
        isRunning = false
        endDate = nil
        phase = .focus
        sessionsInCycle = 0
        phaseLength = Phase.focus.duration
        remaining = phaseLength
        stats.save()
    }

    // MARK: - Logic

    private func tick() {
        guard isRunning, let end = endDate else { return }
        let now = Date()

        if phase == .focus {
            // Count focus time tick by tick (at most 2 s per tick,
            // so time the Mac spends asleep is not counted as focus)
            let delta = min(now, end).timeIntervalSince(lastTick)
            if delta > 0 { stats.add(min(delta, 2)) }
        }
        lastTick = now

        if now >= end {
            if phase == .focus {
                stats.addSession()
                sessionsInCycle += 1
            }
            if phase == .longRest { sessionsInCycle = 0 }
            switchPhase(to: phase == .focus ? nextBreak : .focus, playSound: true)
        } else {
            remaining = end.timeIntervalSince(now)
        }
    }

    private func switchPhase(to newPhase: Phase, playSound: Bool) {
        phase = newPhase
        phaseLength = newPhase.duration
        remaining = phaseLength
        if isRunning {
            endDate = Date().addingTimeInterval(phaseLength)
            lastTick = Date()
        }
        stats.save()
        if playSound {
            NSSound(named: newPhase == .focus ? "Hero" : "Glass")?.play()
            Notifier.phaseStarted(newPhase)
        }
    }
}
