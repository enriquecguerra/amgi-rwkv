package import AppCore
package import SwiftUI
import Theme

package struct CollectionToolbar: ViewModifier {
    private let onSwitchProfile: (AmgiAccount) async -> Void
    private let onSync: () -> Void
    private let onRefresh: () -> Void
    private let refreshDisabled: Bool
    @Environment(\.palette) private var palette
    @ScaledMetric(relativeTo: .body) private var syncGlyphSize: CGFloat = 24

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

                    Button(action: onRefresh) {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: syncGlyphSize))
                            .frame(minWidth: 44, minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel("Refresh study queue")
                    .disabled(refreshDisabled)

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
