//
//  PaletteEnvironment.swift
//  Theme
//
//  Created by Vladimir Gusev on 28.04.2026.
//

public import SwiftUI

public extension EnvironmentValues {
    @Entry var palette: Palette = .vividLight
    @Entry var amgiThemeID: ThemeID = .minimal
}

public extension Color {
    /// Cross-OS color blending: uses perceptual `.mix(with:by:in:)` on iOS 18+ / macOS 15+ / watchOS 11+,
    /// and falls back to linear sRGB interpolation via `resolve(in:)` on iOS 17.
    func amgiMix(with other: Color, by fraction: Double) -> Color {
        if #available(iOS 18, macOS 15, watchOS 11, *) {
            return self.mix(with: other, by: fraction, in: .perceptual)
        }
        let env = EnvironmentValues()
        let a = self.resolve(in: env)
        let b = other.resolve(in: env)
        let t = Float(min(max(fraction, 0), 1))
        let r = Double(a.linearRed * (1 - t) + b.linearRed * t)
        let g = Double(a.linearGreen * (1 - t) + b.linearGreen * t)
        let bl = Double(a.linearBlue * (1 - t) + b.linearBlue * t)
        let op = Double(a.opacity * (1 - t) + b.opacity * t)
        return Color(.sRGBLinear, red: r, green: g, blue: bl, opacity: op)
    }
}

public extension Palette {
    func filledActionBackground(themeID: ThemeID, scheme: ColorScheme) -> Color {
        guard themeID == .doomAnki && scheme == .dark else { return accent }
        return accent.amgiMix(with: .black, by: 0.55)
    }
}

public extension View {
    /// Apply at the app's root view. Reads `ThemeManager` and writes the resolved
    /// `Palette` into the environment plus applies `.preferredColorScheme(...)`
    /// when the user has overridden the system appearance.
    func themedRoot(manager: ThemeManager = .shared) -> some View {
        modifier(ThemedRootModifier(manager: manager))
    }

    /// Shared background for page canvases. Insets and gaps use the same color.
    func amgiPageBackground() -> some View {
        modifier(AmgiPageBackground())
    }

    /// Puts native `Form` and `List` rows on the theme surface, so they match
    /// the custom settings groups. Apply it to a `Group` around the rows, since
    /// row backgrounds do not pass down from the `Form` itself.
    func amgiFormRowBackground() -> some View {
        modifier(AmgiFormRowBackground())
    }
}

private struct AmgiFormRowBackground: ViewModifier {
    @Environment(\.palette) private var palette

    func body(content: Content) -> some View {
        content.listRowBackground(palette.surface)
    }
}

private struct AmgiPageBackground: ViewModifier {
    @Environment(\.palette) private var palette
    @Environment(\.colorScheme) private var scheme

    func body(content: Content) -> some View {
        content.background {
            palette.pageBackground(for: scheme).ignoresSafeArea(.container)
        }
    }
}

private struct ThemedRootModifier: ViewModifier {
    @Bindable var manager: ThemeManager
    @Environment(\.colorScheme) private var systemScheme

    func body(content: Content) -> some View {
        content
            .environment(\.palette, manager.palette(for: systemScheme))
            .environment(\.amgiThemeID, manager.themeID)
            .tint(manager.themeID == .doomAnki ? manager.palette(for: systemScheme).accent : nil)
            .preferredColorScheme(preferredScheme)
    }

    private var preferredScheme: ColorScheme? {
        switch manager.appearance {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}
