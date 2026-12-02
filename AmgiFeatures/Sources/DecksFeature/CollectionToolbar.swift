package import AppCore
package import SwiftUI
import Theme

package struct CollectionToolbar: ViewModifier {
    private let onSwitchProfile: (AmgiAccount) async -> Void
    private let onSync: () -> Void
    @Environment(\.palette) private var palette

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
                HStack(spacing: AmgiSpacing.xs) {
                    Button(action: onSync) {
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .amgiFont(.sectionHeading)
                            .frame(minWidth: 44, minHeight: 44, alignment: .trailing)
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel("Sync")
                    .keyboardShortcut("r", modifiers: .command)

                    Text("·")
                        .foregroundStyle(palette.textSecondary)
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
