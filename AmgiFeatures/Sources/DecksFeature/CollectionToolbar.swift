package import AppCore
package import SwiftUI
import Theme

package struct CollectionToolbar: ViewModifier {
    private let onSwitchProfile: (AmgiAccount) async -> Void
    private let onSync: () -> Void
    @Environment(\.palette) private var palette
    @Environment(\.layoutDirection) private var layoutDirection
    @ScaledMetric(relativeTo: .body) private var syncGlyphSize: CGFloat = 24

    package init(
        onSwitchProfile: @escaping (AmgiAccount) async -> Void,
        onSync: @escaping () -> Void
    ) {
        self.onSwitchProfile = onSwitchProfile
        self.onSync = onSync
    }

    package func body(content: Content) -> some View {
        content.toolbar {
            ToolbarItem(placement: trailingPlacement) {
                HStack(spacing: AmgiSpacing.xs + AmgiSpacing.xxs) {
                    Button(action: onSync) {
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .resizable()
                            .scaledToFit()
                            .frame(width: syncGlyphSize, height: syncGlyphSize)
                            // Extend the tap target toward the outside of the toolbar.
                            .frame(minWidth: 44, minHeight: 44, alignment: .trailing)
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel("Sync")
                    .keyboardShortcut("r", modifiers: .command)

                    Circle()
                        .fill(palette.textSecondary)
                        .frame(width: syncGlyphSize / 8, height: syncGlyphSize / 8)
                        #if os(iOS)
                        // The toolbar Menu adds a leading inset to its visible label.
                        .offset(x: layoutDirection == .leftToRight ? 6 : -6)
                        #endif
                        .accessibilityHidden(true)

                    ProfilePickerMenu(onSwitch: onSwitchProfile)
                }
                .buttonStyle(.plain)
                .foregroundStyle(palette.accent)
                .padding(.trailing, AmgiSpacing.sm)
            }
        }
    }

    private var trailingPlacement: ToolbarItemPlacement {
        #if os(iOS)
        .topBarTrailing
        #else
        .primaryAction
        #endif
    }
}
