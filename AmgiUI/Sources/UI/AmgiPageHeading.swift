#if os(iOS)
import SwiftUI
import Theme

struct AmgiPageHeading: View {
    let title: LocalizedStringKey

    init(_ title: LocalizedStringKey) { self.title = title }

    var body: some View {
        Text(title)
            .amgiFont(size: 34, weight: .bold, relativeTo: .largeTitle)
            .accessibilityAddTraits(.isHeader)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

extension View {
    func amgiScrollingPageChrome(_ title: LocalizedStringKey, collapsed: Bool) -> some View {
        self
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if collapsed {
                        Text(title)
                            .amgiFont(.bodyEmphasis)
                            .lineLimit(1)
                            .accessibilityAddTraits(.isHeader)
                    }
                }
            }
            .toolbarBackground(.ultraThinMaterial, for: .navigationBar)
            .toolbarBackground(collapsed ? .visible : .hidden, for: .navigationBar)
    }
}
#endif
