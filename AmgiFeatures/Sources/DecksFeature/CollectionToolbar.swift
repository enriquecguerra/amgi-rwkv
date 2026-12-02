package import AppCore
package import SwiftUI

package struct CollectionToolbar: ViewModifier {
    private let onSwitchProfile: (AmgiAccount) async -> Void
    private let onSync: () -> Void

    package init(
        onSwitchProfile: @escaping (AmgiAccount) async -> Void,
        onSync: @escaping () -> Void
    ) {
        self.onSwitchProfile = onSwitchProfile
        self.onSync = onSync
    }

    package func body(content: Content) -> some View {
        content.toolbar {
            ToolbarItemGroup(placement: trailingPlacement) {
                Button("Sync", systemImage: "arrow.triangle.2.circlepath", action: onSync)
                    .keyboardShortcut("r", modifiers: .command)
                ProfilePickerMenu(onSwitch: onSwitchProfile)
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
