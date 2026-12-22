import SwiftUI
import AppKit

struct ContentView: View {
    @EnvironmentObject var timer: PomodoroTimer
    @EnvironmentObject var stats: StatsStore
    @ObservedObject private var settings = AppSettings.shared
    @StateObject private var ui = UIState()
    /// false: the menu bar panel, true: the bigger window
    var isWindow = false

    var body: some View {
        if isWindow { windowLayout } else { panelLayout }
    }

    private var panelLayout: some View {
        VStack(spacing: 18) {
            header
            ProgressRing()
            controls
            statTiles

            VStack(alignment: .leading, spacing: 12) {
                RangePicker(selection: $ui.range, colors: timer.phase.colors)
                StatsChart(range: ui.range)
            }
            .padding(14)
            .glassCard()

            footer
        }
        .padding(18)
        .frame(width: 360)
        .background(AnimatedBackground(phase: timer.phase).ignoresSafeArea())
        .environment(\.colorScheme, .dark)
        .animation(.easeInOut(duration: 0.6), value: timer.phase)
    }

    /// Timer on the left, stats and a taller chart on the right
    private var windowLayout: some View {
        HStack(spacing: 24) {
            VStack(spacing: 22) {
                header
                Spacer(minLength: 0)
                ProgressRing(size: 250)
                controls
                Spacer(minLength: 0)
            }
            .frame(width: 340)

            VStack(spacing: 16) {
                statTiles
                VStack(alignment: .leading, spacing: 12) {
                    RangePicker(selection: $ui.range, colors: timer.phase.colors)
                    StatsChart(range: ui.range, height: nil)
                }
                .padding(14)
                .frame(maxHeight: .infinity)
                .glassCard()
                footer
            }
        }
        .padding(24)
        .frame(minWidth: 820, minHeight: 560)
        .background(AnimatedBackground(phase: timer.phase).ignoresSafeArea())
        .environment(\.colorScheme, .dark)
        .animation(.easeInOut(duration: 0.6), value: timer.phase)
        // While the window is open the app shows in the Dock and in Cmd+Tab
        .onAppear { MainWindow.windowDidOpen() }
        .onDisappear { MainWindow.windowDidClose() }
    }

    // MARK: - Sections

    private var header: some View {
        HStack {
            HStack(spacing: 8) {
                ZStack {
                    Circle().fill(LinearGradient(colors: timer.phase.colors,
                                                 startPoint: .topLeading, endPoint: .bottomTrailing))
                    Image(systemName: "timer")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.white)
                }
                .frame(width: 28, height: 28)
                .shadow(color: timer.phase.colors[1].opacity(0.6), radius: 8)

                Text("Pomodoro")
                    .font(.system(.title3, design: .rounded).weight(.bold))
                    .foregroundStyle(.white)
            }
            Spacer()
            if !isWindow {
                OpenWindowButton()
            }
            HStack(spacing: 6) {
                Circle().fill(timer.phase.colors[0]).frame(width: 7, height: 7)
                    .shadow(color: timer.phase.colors[0], radius: 4)
                Text(timer.phase.title.uppercased(with: L10n.locale))
                    .font(.system(size: 11, weight: .heavy, design: .rounded))
                    .tracking(1.2)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 10).padding(.vertical, 6)
            .background(Capsule().fill(Color.white.opacity(0.1)))
            .overlay(Capsule().strokeBorder(Color.white.opacity(0.15), lineWidth: 1))
        }
    }

    private var controls: some View {
        HStack(spacing: 24) {
            CircleIconButton(icon: "arrow.counterclockwise") { timer.reset() }

            Button { timer.toggle() } label: {
                Image(systemName: timer.isRunning ? "pause.fill" : "play.fill")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 66, height: 66)
                    .background(Circle().fill(LinearGradient(colors: timer.phase.colors,
                                                             startPoint: .topLeading,
                                                             endPoint: .bottomTrailing)))
                    .overlay(Circle().strokeBorder(Color.white.opacity(0.35), lineWidth: 1))
                    .shadow(color: timer.phase.colors[1].opacity(0.7), radius: 16, y: 4)
            }
            .buttonStyle(PressableStyle())

            CircleIconButton(icon: "forward.end.fill") { timer.skip() }
        }
    }

    private var statTiles: some View {
        HStack(spacing: 10) {
            StatTile(icon: "flame.fill", title: L10n.today,
                     value: formatDuration(stats.today), colors: [.orange, .pink])
            StatTile(icon: "checkmark.seal.fill", title: L10n.sessionsToday,
                     value: "\(stats.sessionsToday)", colors: [.mint, .teal])
            StatTile(icon: "calendar", title: L10n.thisYear,
                     value: "\(Int(stats.thisYear / 3600)) h", colors: [.blue, .purple])
        }
    }

    private var footer: some View {
        HStack {
            Label("\(settings.focusMinutes) / \(settings.shortBreakMinutes) min",
                  systemImage: "clock")
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundStyle(Color.white.opacity(0.45))
            if stats.location == .iCloud {
                Label(stats.deviceCount > 1 ? L10n.macs(stats.deviceCount) : "iCloud", systemImage: "icloud")
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(Color.white.opacity(0.45))
                    .help(L10n.syncICloud)
            }
            Spacer()
            SettingsMenu()
            Button {
                StatsStore.shared.save()
                NSApp.terminate(nil)
            } label: {
                Label(L10n.quit, systemImage: "power")
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
            }
            .buttonStyle(.plain)
            .foregroundStyle(Color.white.opacity(0.55))
        }
    }
}

// MARK: - Ring

struct ProgressRing: View {
    @EnvironmentObject var timer: PomodoroTimer
    var size: CGFloat = 190

    var body: some View {
        let colors = timer.phase.colors
        ZStack {
            // tick marks like a clock face
            ForEach(0..<60, id: \.self) { i in
                Capsule()
                    .fill(Color.white.opacity(i % 5 == 0 ? 0.35 : 0.12))
                    .frame(width: 2, height: i % 5 == 0 ? 8 : 4)
                    .offset(y: -(size / 2 + 16))
                    .rotationEffect(.degrees(Double(i) * 6))
            }

            Circle().stroke(Color.white.opacity(0.08), lineWidth: 16)

            Circle()
                .trim(from: 0, to: max(0.001, timer.progress))
                .stroke(AngularGradient(colors: colors + [colors[0]], center: .center),
                        style: StrokeStyle(lineWidth: 16, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .shadow(color: colors[1].opacity(0.75), radius: 14)
                .animation(.linear(duration: 1), value: timer.progress)

            // glowing dot at the end of the progress arc
            Circle()
                .fill(Color.white)
                .frame(width: 10, height: 10)
                .shadow(color: .white, radius: 6)
                .offset(y: -size / 2)
                .rotationEffect(.degrees(360 * timer.progress))
                .animation(.linear(duration: 1), value: timer.progress)

            VStack(spacing: 2) {
                Text(timer.phase.emoji).font(.system(size: 24))
                Text(timer.timeString)
                    .font(.system(size: 46, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                Text((timer.isRunning ? L10n.remaining : L10n.paused).uppercased(with: L10n.locale))
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .tracking(1.8)
                    .foregroundStyle(Color.white.opacity(0.5))
            }
        }
        .frame(width: size, height: size)
        .padding(22)
    }
}

// MARK: - Background

struct AnimatedBackground: View {
    let phase: Phase

    var body: some View {
        // Blob motion is driven by the clock, so it never touches the layout of the rest of the view
        TimelineView(.animation(minimumInterval: 1.0 / 24)) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            let a = (sin(t / 4) + 1) / 2   // 0…1
            let b = (cos(t / 5) + 1) / 2   // 0…1
            ZStack {
                LinearGradient(colors: [Color(red: 0.07, green: 0.05, blue: 0.16),
                                        Color(red: 0.13, green: 0.06, blue: 0.22)],
                               startPoint: .top, endPoint: .bottom)
                Circle().fill(phase.colors[0])
                    .frame(width: 260, height: 260).blur(radius: 90).opacity(0.55)
                    .offset(x: -60 - 50 * a, y: -200 - 60 * b)
                Circle().fill(phase.colors[2])
                    .frame(width: 240, height: 240).blur(radius: 90).opacity(0.45)
                    .offset(x: 80 + 40 * b, y: 20 - 60 * a)
                Circle().fill(Color.indigo)
                    .frame(width: 280, height: 280).blur(radius: 100).opacity(0.5)
                    .offset(x: -110 + 50 * a, y: 250 + 50 * b)
            }
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Components

struct CircleIconButton: View {
    let icon: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(Circle().fill(Color.white.opacity(0.1)))
                .overlay(Circle().strokeBorder(Color.white.opacity(0.2), lineWidth: 1))
        }
        .buttonStyle(PressableStyle())
    }
}

struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.9 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

struct StatTile: View {
    let icon: String
    let title: String
    let value: String
    let colors: [Color]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing))
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.white)
            }
            .frame(width: 26, height: 26)
            .shadow(color: colors[0].opacity(0.6), radius: 6)

            Text(value)
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(title)
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundStyle(Color.white.opacity(0.55))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .glassCard(radius: 14)
    }
}

struct RangePicker: View {
    @Binding var selection: ChartRange
    let colors: [Color]

    var body: some View {
        HStack(spacing: 4) {
            ForEach(ChartRange.allCases) { r in
                Text(r.title)
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(selection == r ? Color.white : Color.white.opacity(0.55))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                    .background(
                        Capsule()
                            .fill(LinearGradient(colors: colors, startPoint: .leading, endPoint: .trailing))
                            .shadow(color: colors[1].opacity(0.5), radius: 6)
                            .opacity(selection == r ? 1 : 0)
                            .scaleEffect(selection == r ? 1 : 0.85)
                    )
                    .contentShape(Capsule())
                    .onTapGesture {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { selection = r }
                    }
            }
        }
        .padding(4)
        .background(Capsule().fill(Color.black.opacity(0.25)))
    }
}

extension View {
    /// Translucent "glass" card
    func glassCard(radius: CGFloat = 18) -> some View {
        background(
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .fill(Color.white.opacity(0.07))
                .overlay(
                    RoundedRectangle(cornerRadius: radius, style: .continuous)
                        .strokeBorder(LinearGradient(colors: [Color.white.opacity(0.25), Color.white.opacity(0.03)],
                                                     startPoint: .topLeading, endPoint: .bottomTrailing),
                                      lineWidth: 1)
                )
        )
    }
}

// MARK: - View state (no @State, so it also builds with just the Command Line Tools)

final class UIState: ObservableObject {
    @Published var range: ChartRange = .week
}
