//
//  SettingsRow.swift
//  SettingsFeature
//
//  Created by Vladimir Gusev on 05.08.2026.
//

import SwiftUI
import Theme
import UI

// MARK: - Tone

/// What a settings row is about. The tile colour follows from the meaning,
/// so the same kind of setting has the same colour on every page. In Doom
/// these resolve to the Monokai Pro hues.
enum SettingsTone {
    /// Themes, fonts, OLED, Compact, bar visibility and bar colours. Purple.
    case appearance
    /// Profiles, sync servers, sign-in, and links out of the app. Cyan.
    case account
    /// Review flow, scheduling, and RWKV. Green.
    case study
    /// Templates, the code editor, tags, audio, and media. Orange.
    case content
    /// Dashboards, statistics, counts, intervals, and feedback. Yellow.
    case progress
    /// Database, backups, empty cards, and app information. Gray.
    case system
    /// Actions that delete or disconnect. Red.
    case destructive

    func color(_ palette: Palette) -> Color {
        switch self {
        case .appearance:  palette.cardStateMature
        case .account:     palette.accent
        case .study:       palette.cardStateReview
        case .content:     palette.cardStateLearning
        case .progress:    palette.distinctYellow
        case .system:      palette.textSecondary
        case .destructive: palette.cardStateRelearn
        }
    }
}

// MARK: - Icon tile

/// The 30pt filled glyph tile, in the style of iOS Settings.
struct SettingsIconTile: View {
    @Environment(\.palette) private var palette
    @Environment(\.amgiThemeID) private var themeID
    @Environment(\.colorScheme) private var colorScheme

    let systemImage: String
    let tone: SettingsTone

    var body: some View {
        Image(systemName: systemImage)
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(glyphColor)
            .frame(width: 30, height: 30)
            .background(
                tone.color(palette),
                in: RoundedRectangle(cornerRadius: AmgiRadius.small, style: .continuous)
            )
            .accessibilityHidden(true)
    }

    /// Monokai Pro's dark-scheme hues are light, so Doom Dark draws its
    /// glyphs in the page black. Every other palette uses white, as iOS does.
    private var glyphColor: Color {
        themeID == .doomAnki && colorScheme == .dark ? palette.background : .white
    }
}

// MARK: - Row

/// One settings row: tinted 30pt glyph tile, title, optional trailing
/// value, chevron. Mirrors `.row` in the design's `styles.css`
/// (44pt minimum height, 17pt title, value in secondary text).
struct SettingsRowLink<Destination: View>: View {
    @Environment(\.palette) private var palette

    let title: String
    let systemImage: String
    let tone: SettingsTone
    var detail: String?
    @ViewBuilder let destination: () -> Destination

    var body: some View {
        NavigationLink {
            destination()
        } label: {
            HStack(spacing: AmgiSpacing.md) {
                iconTile
                Text(title)
                    .amgiFont(.body)
                    .foregroundStyle(palette.textPrimary)
                Spacer(minLength: AmgiSpacing.sm)
                if let detail {
                    Text(detail)
                        .amgiFont(.body)
                        .foregroundStyle(palette.textSecondary)
                        .lineLimit(1)
                }
                chevron
            }
            .padding(.horizontal, AmgiSpacing.lg)
            .padding(.vertical, AmgiSpacing.md)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.pressScale)
    }

    private var iconTile: some View {
        SettingsIconTile(systemImage: systemImage, tone: tone)
    }

    private var chevron: some View {
        Image(systemName: "chevron.right")
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(palette.textTertiary)
    }
}

// MARK: - Group chrome

/// An inset group of rows with the system inset-grouped shape: the system
/// section radius, no outline and no shadow. The theme's surface colour
/// against the page background is what separates it, as in a native `Form`.
struct SettingsGroup<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        AmgiCard(
            background: .surface,
            cornerRadius: AmgiRadius.groupedSection,
            contentInsets: EdgeInsets(),
            showsOutline: false
        ) {
            VStack(spacing: 0) { content() }
        }
        .padding(.horizontal, AmgiSpacing.screenHorizontal)
    }
}

/// Hairline between two rows, inset to the tile's leading edge.
struct SettingsSeparator: View {
    @Environment(\.palette) private var palette

    var body: some View {
        palette.separator
            .frame(height: 0.5)
            .padding(.leading, AmgiSpacing.lg)
    }
}

/// `.section-header` — uppercase, tracked, tertiary. Leading inset lands on
/// the row content (group margin + row padding), not on the screen edge.
struct SettingsSectionHeader: View {
    @Environment(\.palette) private var palette

    let title: String

    var body: some View {
        Text(title)
            .amgiFont(.micro)
            .fontWeight(.semibold)
            .textCase(.uppercase)
            .foregroundStyle(palette.textTertiary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.leading, AmgiSpacing.screenHorizontal + AmgiSpacing.lg)
            .padding(.top, AmgiSpacing.xl)
            .padding(.bottom, AmgiSpacing.sm)
    }
}
