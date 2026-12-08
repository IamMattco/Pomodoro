import Foundation
import AppKit
import SwiftUI

enum Phase {
    case focus, rest

    var duration: TimeInterval { self == .focus ? 25 * 60 : 5 * 60 }
    var title: String { self == .focus ? "Skupienie" : "Przerwa" }
    var emoji: String { self == .focus ? "🍅" : "☕️" }
    var colors: [Color] {
        self == .focus
            ? [Color(red: 1.0, green: 0.55, blue: 0.25),   // pomarańcz
               Color(red: 1.0, green: 0.25, blue: 0.45),   // malina
               Color(red: 0.80, green: 0.25, blue: 0.95)]  // fiolet
            : [Color(red: 0.35, green: 0.95, blue: 0.75),  // mięta
               Color(red: 0.10, green: 0.75, blue: 0.80),  // morski
               Color(red: 0.30, green: 0.55, blue: 1.0)]   // błękit
    }
    var mainColor: Color { self == .focus ? .red : .green }
}

final class PomodoroTimer: ObservableObject {
    static let shared = PomodoroTimer()

    @Published private(set) var phase: Phase = .focus
    @Published private(set) var remaining: TimeInterval = Phase.focus.duration
    @Published private(set) var isRunning = false

    private var endDate: Date?
    private var lastTick = Date()
    private var ticker: Timer?
    private let stats = StatsStore.shared

    private init() {
        let t = Timer(timeInterval: 1, repeats: true) { [weak self] _ in self?.tick() }
        RunLoop.main.add(t, forMode: .common) // tyka także przy otwartym menu
        ticker = t
        start() // startuje od razu po włączeniu aplikacji
    }

    var progress: Double { 1 - remaining / phase.duration }

    var timeString: String {
        let total = Int(remaining.rounded(.up))
        return String(format: "%02d:%02d", total / 60, total % 60)
    }

    // MARK: - Sterowanie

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

    func skip() { switchPhase(to: phase == .focus ? .rest : .focus, playSound: false) }

    func reset() {
        isRunning = false
        endDate = nil
        phase = .focus
        remaining = Phase.focus.duration
        stats.save()
    }

    // MARK: - Logika

    private func tick() {
        guard isRunning, let end = endDate else { return }
        let now = Date()

        if phase == .focus {
            // Liczymy czas skupienia sekunda po sekundzie (max 2 s na tick,
            // żeby uśpienie Maca nie zostało policzone jako skupienie)
            let delta = min(now, end).timeIntervalSince(lastTick)
            if delta > 0 { stats.add(min(delta, 2)) }
        }
        lastTick = now

        if now >= end {
            if phase == .focus { stats.addSession() }
            switchPhase(to: phase == .focus ? .rest : .focus, playSound: true)
        } else {
            remaining = end.timeIntervalSince(now)
        }
    }

    private func switchPhase(to newPhase: Phase, playSound: Bool) {
        phase = newPhase
        remaining = newPhase.duration
        if isRunning {
            endDate = Date().addingTimeInterval(newPhase.duration)
            lastTick = Date()
        }
        stats.save()
        if playSound {
            NSSound(named: newPhase == .focus ? "Hero" : "Glass")?.play()
        }
    }
}
