//
//  PaletteEnvironment.swift
//  Theme
//
//  Created by Vladimir Gusev on 28.04.2026.
//

public import SwiftUI

/// Shared UserDefaults keys for Focus screen animation toggles.
public enum FocusAnimationPreferences {
    public static let breatheKey = "amgi.focus.anim.breathe"
    public static let orbitKey = "amgi.focus.anim.orbit"
    public static let swayKey = "amgi.focus.anim.sway"
    public static let shineKey = "amgi.focus.anim.shine"
    public static let sparklesKey = "amgi.focus.anim.sparkles"
    public static let spinKey = "amgi.focus.anim.spin"
    /// Off by default: grabbing a point of the star turns and spins it instead of stretching it.
    public static let stretchKey = "amgi.focus.anim.stretch"
}

public extension EnvironmentValues {
    @Entry var palette: Palette = .vividLight
    @Entry var amgiThemeID: ThemeID = .minimal
}

public extension Palette {
    func filledActionBackground(themeID: ThemeID, scheme: ColorScheme) -> Color {
        guard themeID == .doomAnki && scheme == .dark else { return accent }
        return accent.mix(with: .black, by: 0.55, in: .perceptual)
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
