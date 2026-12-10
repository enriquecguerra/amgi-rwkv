//
//  DeckTileGlyph.swift
//  UI
//
//  Created by Vladimir Gusev on 14.05.2026.
//

import SwiftUI
import Theme

/// Computes the per-deck tile glyph + tint for the Library deck row.
/// Pure function over the deck name + palette. Internal — exposed only
/// to `@testable` consumers and `DeckListRowView`'s private subviews.
enum DeckTileGlyph {
    struct Resolved: Equatable, Sendable {
        let display: String
        let mode: Mode

        enum Mode: Equatable, Sendable {
            case emoji
            case letter(tint: Color)
            case monogram(tint: Color)
        }
    }

    static func resolve(deckName: String, depth: Int? = nil, palette: Palette) -> Resolved {
        let trimmed = deckName.trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedTint = depth.map { tint(forDepth: $0, palette: palette) } ?? tint(for: trimmed, palette: palette)
        if palette.deckGlyph == .monogram {
            // Strip a leading emoji (and following space) so "📚 Books" → "B".
            var name = trimmed
            if let first = name.first, isEmojiPresentation(first) {
                name = String(name.dropFirst()).trimmingCharacters(in: .whitespaces)
            }
            return Resolved(
                display: abbreviation(from: name),
                mode: .monogram(tint: resolvedTint)
            )
        }
        if let firstChar = trimmed.first, isEmojiPresentation(firstChar) {
            return Resolved(display: String(firstChar), mode: .emoji)
        }
        return Resolved(
            display: abbreviation(from: trimmed),
            mode: .letter(tint: resolvedTint)
        )
    }

    static func hierarchyDepth(of fullName: String) -> Int {
        var depth = 0
        var index = fullName.startIndex
        while index < fullName.endIndex {
            let next = fullName.index(after: index)
            if next < fullName.endIndex, fullName[index] == ":", fullName[next] == ":" {
                depth += 1
                index = fullName.index(after: next)
            } else {
                index = next
            }
        }
        return depth
    }

    /// Hierarchy depth tiers, in order: purple, blue, green, yellow, orange, red.
    static func depthTiers(palette: Palette) -> [Color] {
        [
            palette.cardStateMature,
            palette.cardStateNew,
            palette.cardStateReview,
            palette.distinctYellow,
            palette.cardStateLearning,
            palette.cardStateRelearn
        ]
    }

    private static func tint(forDepth depth: Int, palette: Palette) -> Color {
        let tiers = depthTiers(palette: palette)
        return tiers[max(0, depth) % tiers.count]
    }

    private static func isEmojiPresentation(_ c: Character) -> Bool {
        guard let first = c.unicodeScalars.first, first.properties.isEmoji else { return false }
        return first.properties.isEmojiPresentation
            || c.unicodeScalars.contains(where: { $0 == "\u{FE0F}" })
    }

    private static func abbreviation(from name: String) -> String {
        let words = name.split(separator: " ").prefix(2)
        let letters = words.compactMap { $0.first.map(String.init) }.joined().uppercased()
        return letters.isEmpty ? "?" : String(letters.prefix(2))
    }

    private static func tint(for name: String, palette: Palette) -> Color {
        let palette6: [Color] = [
            palette.cardStateNew,
            palette.cardStateLearning,
            palette.cardStateReview,
            palette.cardStateMature,
            palette.cardStateRelearn,
            palette.cardStateSuspended
        ]
        var hash = 5381
        for byte in name.utf8 {
            hash = ((hash << 5) &+ hash) &+ Int(byte)
        }
        return palette6[abs(hash) % palette6.count]
    }
}
