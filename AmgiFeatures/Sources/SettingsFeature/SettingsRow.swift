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

/// Icon-tile tint for a settings row.
///
/// The design mock (`amgi-settings.jsx`) spells these as raw hues —
/// `#bf5af2`, `#ff9f0a`, `#30d158`, `#8e8e93`. Every one of them is
/// already a slot the theme JSONs define, so the cases name the palette
/// role rather than the colour: the tiles re-tint with the active theme
/// instead of pinning the default theme's values, which is what keeps
/// mono-light and mono-dark legible.
enum SettingsTone {
    case accent
    case info
    case review
    case learning
    case mature
    case danger
    case neutral
    case link
    case yellow

    func color(_ palette: Palette) -> Color {
        switch self {
        case .accent:   palette.accent             // mock #0a84ff
        case .info:     palette.info               // mock #5ac8fa
        case .review:   palette.cardStateReview    // mock #30d158
        case .learning: palette.cardStateLearning  // mock #ff9f0a
        case .mature:   palette.cardStateMature    // mock #bf5af2
        case .danger:   palette.cardStateRelearn   // mock #ff453a
        case .neutral:  palette.textSecondary      // mock #8e8e93
        case .link:     palette.link               // mock #5e5ce6
        case .yellow:   palette.distinctYellow
        }
    }
}

// MARK: - Icon visibility

extension EnvironmentValues {
    /// Icon tiles follow the iOS Settings model: they appear on the top-level
    /// Settings page only, one colour per section. Sub-pages are plain rows.
    @Entry var settingsShowsRowIcons = false
}

// MARK: - Icon tile

/// The 30pt filled glyph tile, iOS Settings style. Renders nothing outside
/// the top-level Settings page, so rows on sub-pages fall back to plain text.
struct SettingsIconTile: View {
    @Environment(\.palette) private var palette
    @Environment(\.amgiThemeID) private var themeID
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.settingsShowsRowIcons) private var showsIcons

    let systemImage: String
    let tone: SettingsTone

    var body: some View {
        if showsIcons {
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
                .environment(\.settingsShowsRowIcons, false)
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
