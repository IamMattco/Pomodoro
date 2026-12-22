import SwiftUI
import Charts

enum ChartRange: CaseIterable, Identifiable {
    case week, month, year
    var id: Self { self }

    var title: String {
        switch self {
        case .week: return L10n.workWeek
        case .month: return L10n.month
        case .year: return L10n.year
        }
    }
}

struct StatsChart: View {
    @EnvironmentObject var stats: StatsStore
    let range: ChartRange
    /// nil: take all the height there is (the window)
    var height: CGFloat? = 150

    private var items: [BarItem] {
        switch range {
        case .week: return stats.weekBars()
        case .month: return stats.monthBars()
        case .year: return stats.yearBars()
        }
    }

    private var unit: String { range == .year ? "h" : "min" }

    private var xLabels: [String] {
        range == .month ? ["1", "5", "10", "15", "20", "25", "30"] : items.map(\.id)
    }

    private var summary: String {
        let total = items.reduce(0) { $0 + $1.value }
        return range == .year
            ? String(format: "%.1f h", total)
            : formatDuration(total * 60)
    }

    private func valueLabel(_ v: Double) -> String {
        range == .year ? String(format: "%.1f h", v) : "\(Int(v)) min"
    }

    private let normal = LinearGradient(colors: [Color.indigo, Color.purple, Color(red: 0.55, green: 0.6, blue: 1)],
                                        startPoint: .bottom, endPoint: .top)
    private let current = LinearGradient(colors: [Color.pink, Color.orange, Color.yellow],
                                         startPoint: .bottom, endPoint: .top)

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(L10n.yourFocus)
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Spacer()
                Text(summary)
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .background(Capsule().fill(Color.white.opacity(0.12)))
            }

            Chart(items) { item in
                BarMark(x: .value(L10n.period, item.id),
                        y: .value(unit, item.value),
                        width: .ratio(range == .month ? 0.7 : 0.55))
                    .foregroundStyle(item.highlight ? current : normal)
                    .cornerRadius(range == .month ? 2 : 6)
                    .annotation(position: .top, spacing: 4) {
                        if item.highlight && item.value > 0 {
                            Text(valueLabel(item.value))
                                .font(.system(size: 10, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 6).padding(.vertical, 2)
                                .background(Capsule().fill(Color.orange.opacity(0.35)))
                        }
                    }
            }
            .chartXAxis {
                AxisMarks(values: xLabels) { _ in
                    AxisValueLabel()
                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.6))
                }
            }
            .chartYAxis {
                AxisMarks(position: .leading) { _ in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [3, 3]))
                        .foregroundStyle(Color.white.opacity(0.12))
                    AxisValueLabel()
                        .font(.system(size: 9, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.45))
                }
            }
            .frame(height: height)
            .frame(maxHeight: height == nil ? .infinity : nil)
            .animation(.spring(response: 0.5, dampingFraction: 0.8), value: range)
        }
    }
}
