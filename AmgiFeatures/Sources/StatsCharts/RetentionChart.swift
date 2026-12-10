//
//  RetentionChart.swift
//  StatsCharts
//
//  Created by Vladimir Gusev on 27.03.2026.
//

public import SwiftUI
import Theme
import UI
public import AnkiKit

public struct RetentionChart: View {
    let trueRetention: TrueRetentionStats

    public init(trueRetention: TrueRetentionStats) {
        self.trueRetention = trueRetention
    }

    @Environment(\.palette) private var palette

    private struct RetentionRow: Identifiable {
        let id: String
        let label: String
        let youngRate: Double?
        let matureRate: Double?
    }

    private var rows: [RetentionRow] {
        func row(_ label: String, _ r: TrueRetentionStats.TrueRetention) -> RetentionRow {
            let youngTotal = r.youngPassed + r.youngFailed
            let matureTotal = r.maturePassed + r.matureFailed
            let youngRate: Double? = youngTotal > 0 ? Double(r.youngPassed) / Double(youngTotal) : nil
            let matureRate: Double? = matureTotal > 0 ? Double(r.maturePassed) / Double(matureTotal) : nil
            return RetentionRow(
                id: label,
                label: label,
                youngRate: youngRate,
                matureRate: matureRate
            )
        }
        return [
            row("Today", trueRetention.today),
            row("Yesterday", trueRetention.yesterday),
            row("Week", trueRetention.week),
            row("Month", trueRetention.month),
            row("Year", trueRetention.year),
            row("All Time", trueRetention.allTime),
        ]
    }

    public var body: some View {
        AmgiCard(
            background: .surface,
            cornerRadius: AmgiRadius.groupedSection,
            contentInsets: EdgeInsets(top: 16, leading: 16, bottom: 16, trailing: 16)
        ) {
            VStack(alignment: .leading, spacing: 8) {
                Text("True Retention").amgiFont(.bodyEmphasis)

                Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 6) {
                    GridRow {
                        Text("Period").amgiFont(.captionBold).foregroundStyle(palette.textSecondary)
                        Text("Young").amgiFont(.captionBold).foregroundStyle(palette.textSecondary)
                        Text("Mature").amgiFont(.captionBold).foregroundStyle(palette.textSecondary)
                    }
                    Divider()
                    ForEach(rows) { row in
                        GridRow {
                            Text(row.label).amgiFont(.caption)
                            retentionBadge(row.youngRate)
                            retentionBadge(row.matureRate)
                        }
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(row.label)
                        .accessibilityValue(
                            "Young \(retentionSpeech(row.youngRate)), mature \(retentionSpeech(row.matureRate))"
                        )
                    }
                }
                AmgiJustifiedText(
                    "A dash means no reviews. Green is 90% or higher, orange is 80% to under 90%, and red is below 80%.",
                    style: .micro,
                    color: palette.textSecondary
                )
            }
        }
    }
}

private extension RetentionChart {
    func retentionBadge(_ rate: Double?) -> some View {
        Text(rate.map { "\(Int($0 * 100))%" } ?? "—")
            .amgiFont(.captionBold)
            .monospacedDigit()
            .foregroundStyle(retentionColor(rate))
    }

    func retentionSpeech(_ rate: Double?) -> String {
        rate.map { ChartSpeech.percent($0 * 100) } ?? "no reviews"
    }

    func retentionColor(_ rate: Double?) -> Color {
        guard let rate else { return palette.textSecondary }
        if rate >= 0.9 { return palette.positive }
        if rate >= 0.8 { return palette.warning }
        return palette.danger
    }
}

// MARK: - Preview

#if DEBUG
#Preview {
    RetentionChart(trueRetention: .sample)
        .padding()
}
#endif
