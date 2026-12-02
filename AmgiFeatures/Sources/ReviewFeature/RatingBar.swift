//
//  RatingBar.swift
//  ReviewFeature
//
//  Created by Vladimir Gusev on 20.07.2026.
//

import SwiftUI
import Theme
import AnkiKit

/// Filled grade controls with the next interval above each label.
struct RatingBar: View {
    let intervals: [Rating: String]
    let showIntervals: Bool
    let isDisabled: Bool
    let shortcutsEnabled: Bool
    let onRate: (Rating) -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.palette) private var palette
    @Environment(\.amgiThemeID) private var themeID
    @Environment(\.colorScheme) private var colorScheme

    private var gradeLabelColor: Color {
        themeID == .doomAnki && colorScheme == .dark ? .black : .white
    }

    private struct Choice {
        let rating: Rating
        let key: Character
    }

    private var choices: [Choice] {
        [
            Choice(rating: .again, key: "1"),
            Choice(rating: .hard, key: "2"),
            Choice(rating: .good, key: "3"),
            Choice(rating: .easy, key: "4"),
        ]
    }

    var body: some View {
        layout
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
    }

    @ViewBuilder
    private var layout: some View {
        if dynamicTypeSize.isAccessibilitySize {
            Grid(horizontalSpacing: 10, verticalSpacing: 10) {
                GridRow {
                    ratingCard(choices[0])
                    ratingCard(choices[1])
                }
                GridRow {
                    ratingCard(choices[2])
                    ratingCard(choices[3])
                }
            }
        } else {
            HStack(spacing: 10) {
                ForEach(choices, id: \.rating) { ratingCard($0) }
            }
        }
    }

    private func ratingCard(_ choice: Choice) -> some View {
        let tone = choice.rating == .hard ? palette.cardStateLearning : choice.rating.reviewColor(in: palette)
        let fill = themeID == .doomAnki
            ? tone.mix(with: palette.surfaceElevated, by: colorScheme == .dark ? 0.18 : 0, in: .perceptual)
            : choice.rating.reviewButtonFill
        return ratingCard(choice.rating, label: choice.rating.reviewLabel, color: fill)
            .keyboardShortcut(
                shortcutsEnabled
                    ? KeyboardShortcut(KeyEquivalent(choice.key), modifiers: [])
                    : nil
            )
    }

    private func ratingCard(_ rating: Rating, label: String, color: Color) -> some View {
        Button {
            onRate(rating)
        } label: {
            VStack(spacing: 2) {
                if showIntervals {
                    Text(intervals[rating] ?? " ")
                        .amgiFont(.caption)
                        .foregroundStyle(gradeLabelColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
                Text(label)
                    .amgiFont(.bodyEmphasis)
                    .foregroundStyle(gradeLabelColor)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
            .frame(minHeight: 44)
            .background(color, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
        }
        .buttonStyle(.pressScale)
        .disabled(isDisabled)
        .accessibilityLabel("\(label)\(showIntervals ? ", next in \(intervals[rating] ?? "")" : "")")
    }
}

extension Rating {
    var reviewLabel: String {
        switch self {
        case .again: "Again"
        case .hard: "Hard"
        case .good: "Good"
        case .easy: "Easy"
        }
    }

    fileprivate var reviewButtonFill: Color {
        switch self {
        case .again: Color(red: 0.64, green: 0.19, blue: 0.22)
        case .hard: Color(red: 0.61, green: 0.34, blue: 0.02)
        case .good: Color(red: 0.05, green: 0.46, blue: 0.22)
        case .easy: Color(red: 0.05, green: 0.38, blue: 0.77)
        }
    }

    func reviewColor(in palette: Palette) -> Color {
        switch self {
        case .again: palette.danger
        case .hard: palette.warning
        case .good: palette.positive
        case .easy: palette.info
        }
    }
}

#if DEBUG
#Preview("Rating bar") {
    RatingBar(
        intervals: [.again: "<1m", .hard: "8m", .good: "10m", .easy: "4d"],
        showIntervals: true,
        isDisabled: false,
        shortcutsEnabled: true,
        onRate: { _ in }
    )
}

#Preview("Rating bar · accessibility size") {
    RatingBar(
        intervals: [.again: "<1m", .hard: "8m", .good: "10m", .easy: "4d"],
        showIntervals: true,
        isDisabled: false,
        shortcutsEnabled: true,
        onRate: { _ in }
    )
    .dynamicTypeSize(.accessibility3)
}
#endif
