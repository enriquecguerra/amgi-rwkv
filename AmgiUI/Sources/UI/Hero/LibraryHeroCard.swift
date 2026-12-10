//
//  LibraryHeroCard.swift
//  UI
//
//  Created by Vladimir Gusev on 14.05.2026.
//

public import SwiftUI
import Theme

/// Library summary with a review button and a 14-day activity sparkline.
public struct LibraryHeroCard: View {
    let data: HeroData
    let isUnfiltered: Bool
    let canStart: Bool
    let onStartReview: () -> Void

    @Environment(\.palette) private var palette
    @Environment(\.amgiThemeID) private var themeID

    /// `isUnfiltered` labels the count as the pool before queue filtering.
    /// `canStart` defaults to "something is due". Today passes its queue
    /// total, because the session starts from the queue, not the pool.
    public init(
        data: HeroData,
        isUnfiltered: Bool = true,
        canStart: Bool? = nil,
        onStartReview: @escaping () -> Void
    ) {
        self.data = data
        self.isUnfiltered = isUnfiltered
        self.canStart = canStart ?? (data.totalDue > 0)
        self.onStartReview = onStartReview
    }

    public var body: some View {
        AmgiHeroSummary(
            eyebrow: "Due today",
            bigNumber: "\(data.totalDue)",
            subtitle: subtitleText,
            background: heroGradient,
            decoration: {
                if data.streak > 0 {
                    HStack(spacing: AmgiSpacing.xs) {
                        Image(systemName: "flame.fill")
                            .amgiFont(size: 12, weight: .bold, relativeTo: .footnote)
                        Text("\(data.streak)")
                            .amgiFont(size: 14, weight: .semibold, relativeTo: .footnote)
                            .lineLimit(1)
                    }
                    .fixedSize()
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .foregroundStyle(themeID == .doomAnki ? palette.warning : .white)
                    .background(.white.opacity(0.22), in: Capsule())
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(data.streak)-day review streak")
                }
            },
            footer: {
                VStack(spacing: 12) {
                    Button(action: onStartReview) {
                        Label("Start today's review", systemImage: "play.fill")
                            .frame(maxWidth: .infinity)
                            .amgiFont(size: 16, weight: .semibold, relativeTo: .body)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .tint(.white.opacity(0.22))
                    .foregroundStyle(.white)
                    .disabled(!canStart)

                    SparklineBars(values: data.last14Days ?? Array(repeating: 0, count: 14))
                        .frame(height: 28)
                        .redacted(reason: data.last14Days == nil ? .placeholder : [])
                }
            }
        )
    }

    private var subtitleText: String {
        let base = "cards across \(data.deckCount) deck\(data.deckCount == 1 ? "" : "s")"
        return isUnfiltered ? base + " (before queue filtering)" : base
    }

    private var heroGradient: AmgiCardBackground {
        if themeID == .doomAnki {
            return .gradient(
                start: palette.accent.mix(with: .black, by: 0.75, in: .perceptual),
                end: palette.cardStateMature.mix(with: .black, by: 0.68, in: .perceptual),
                angle: .degrees(155)
            )
        }
        return .gradient(
            start: palette.accent,
            end: Color(red: 0.37, green: 0.36, blue: 0.91), // #5E5CE6 Apple indigo
            angle: .degrees(155)
        )
    }
}

// MARK: - 14-day sparkline

private struct SparklineBars: View {
    let values: [Int]

    var body: some View {
        let maxValue = max(values.max() ?? 0, 1)
        GeometryReader { geo in
            HStack(alignment: .bottom, spacing: 4) {
                ForEach(Array(values.enumerated()), id: \.offset) { _, value in
                    // A zero day is a faint baseline tick, not a short bar —
                    // the 4pt floor otherwise renders 0 and 1 identically, and
                    // an all-zero series as 14 stubs that read as real data.
                    RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                        .fill(.white.opacity(value == 0 ? 0.18 : 0.55))
                        .frame(height: value == 0
                               ? 2
                               : max(4, geo.size.height * CGFloat(value) / CGFloat(maxValue)))
                }
            }
            .frame(maxWidth: .infinity, alignment: .bottom)
        }
    }
}

// MARK: - Previews

#if DEBUG
#Preview("Populated") {
    LibraryHeroCard(
        data: HeroData(
            totalDue: 680,
            deckCount: 7,
            streak: 36,
            last14Days: [3, 5, 2, 7, 6, 9, 4, 8, 6, 5, 7, 3, 8, 5]
        ),
        onStartReview: {}
    )
    .padding(16)
    .background(Color.gray.opacity(0.12))
    .environment(\.palette, .vividLight)
}

#Preview("Zero due — CTA disabled") {
    LibraryHeroCard(
        data: HeroData(
            totalDue: 0,
            deckCount: 4,
            last14Days: [3, 5, 0, 0, 6, 9, 4, 8, 6, 0, 7, 3, 8, 0]
        ),
        onStartReview: {}
    )
    .padding(16)
    .background(Color.gray.opacity(0.12))
    .environment(\.palette, .vividLight)
}

#Preview("Activity loading") {
    LibraryHeroCard(
        data: HeroData(
            totalDue: 42,
            deckCount: 3,
            last14Days: nil
        ),
        onStartReview: {}
    )
    .padding(16)
    .background(Color.gray.opacity(0.12))
    .environment(\.palette, .vividLight)
}
#endif
