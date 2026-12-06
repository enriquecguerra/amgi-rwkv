package import AppCore
package import SwiftUI
import Theme

package struct CollectionToolbar: ViewModifier {
    private let onSwitchProfile: (AmgiAccount) async -> Void
    private let onSync: () -> Void
    private let onRefresh: () -> Void
    private let refreshDisabled: Bool
    @Environment(\.palette) private var palette
    @ScaledMetric(relativeTo: .body) private var toolbarGlyphSize: CGFloat = 21

    package init(
        onSwitchProfile: @escaping (AmgiAccount) async -> Void,
        onSync: @escaping () -> Void,
        onRefresh: @escaping () -> Void,
        refreshDisabled: Bool
    ) {
        self.onSwitchProfile = onSwitchProfile
        self.onSync = onSync
        self.onRefresh = onRefresh
        self.refreshDisabled = refreshDisabled
    }

    package func body(content: Content) -> some View {
        content.toolbar {
            ToolbarItem(placement: trailingPlacement) {
                HStack(spacing: AmgiSpacing.xs) {
                    Button(action: onSync) {
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .resizable()
                            .scaledToFit()
                            .frame(width: toolbarGlyphSize, height: toolbarGlyphSize)
                            .frame(minWidth: 44, minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel("Sync")
                    .keyboardShortcut("r", modifiers: .command)

                    Button(action: onRefresh) {
                        Image(systemName: "arrow.clockwise")
                            .resizable()
                            .scaledToFit()
                            .frame(width: toolbarGlyphSize, height: toolbarGlyphSize)
                            .frame(minWidth: 44, minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel("Refresh study queue")
                    .disabled(refreshDisabled)

                    ProfilePickerMenu(glyphSize: toolbarGlyphSize, onSwitch: onSwitchProfile)
                }
                .buttonStyle(.plain)
                .foregroundStyle(palette.accent)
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
