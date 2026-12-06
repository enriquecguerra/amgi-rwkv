//
//  LibraryListContent.swift
//  UI
//
//  Created by Vladimir Gusev on 15.05.2026.
//

// iOS-only component — Menu/popover/listRowSeparator APIs are unavailable on watchOS.
#if !os(watchOS)
public import SwiftUI
import Theme

public struct LibraryListContent: View {
    public enum State: Equatable, Hashable, Sendable {
        case loading
        case empty
        case failed(String)
        case loaded(rows: [DeckRowViewData], estimatedMinutes: Int?)
    }

    public enum CollectionAction {
        case browse, addNote, importDeck
    }

    let state: State
    let selectedDeckID: Int64?
    let onRefresh: () async -> Void
    let onTapDeck: (DeckRowViewData) -> Void
    let onDeleteDeck: (Int64) async -> Void
    let onRenameDeck: (DeckRowViewData) -> Void
    let onCreateDeck: () -> Void
    let onCollectionAction: ((CollectionAction) -> Void)?

    @AppStorage("appearance_deck_layout") private var layout: DeckLayout = .list
    @SwiftUI.State private var expandedDeckIDs: Set<Int64> = []
    @Environment(\.palette) private var palette
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    public init(
        state: State,
        selectedDeckID: Int64? = nil,
        onRefresh: @escaping () async -> Void,
        onTapDeck: @escaping (DeckRowViewData) -> Void,
        onDeleteDeck: @escaping (Int64) async -> Void,
        onRenameDeck: @escaping (DeckRowViewData) -> Void,
        onCreateDeck: @escaping () -> Void,
        onCollectionAction: ((CollectionAction) -> Void)? = nil
    ) {
        self.state = state
        self.selectedDeckID = selectedDeckID
        self.onRefresh = onRefresh
        self.onTapDeck = onTapDeck
        self.onDeleteDeck = onDeleteDeck
        self.onRenameDeck = onRenameDeck
        self.onCreateDeck = onCreateDeck
        self.onCollectionAction = onCollectionAction
    }

    public var body: some View {
        switch state {
        case .loading:
            ProgressView()
        case .empty:
            List {
                Section {
                    ContentUnavailableView(
                        "No Decks", systemImage: "rectangle.stack",
                        description: Text("Sync or create a deck to get started.")
                    )
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                    if onCollectionAction == nil {
                        Button("Create Deck", action: onCreateDeck)
                    }
                }
                collectionActions
            }
            .modifier(LibraryListChrome(onRefresh: onRefresh))
        case .failed(let message):
            ContentUnavailableView {
                Label("Couldn't Load Decks", systemImage: "exclamationmark.triangle")
            } description: {
                Text(message)
            } actions: {
                Button("Try Again") { Task { await onRefresh() } }
                    .buttonStyle(.borderedProminent)
            }
        case .loaded(let rows, let estimatedMinutes):
            loadedList(rows: rows, estimatedMinutes: estimatedMinutes)
        }
    }

    @ViewBuilder
    private func loadedList(rows: [DeckRowViewData], estimatedMinutes: Int?) -> some View {
        List {
            Section {
                switch layout {
                case .list:
                    let visible = visibleRows(rows)
                    ForEach(Array(visible.enumerated()), id: \.element.id) { index, item in
                        treeRow(item)
                            .modifier(DeckRowChrome(
                                isSelected: item.id == selectedDeckID,
                                isFirst: index == 0,
                                isLast: index == visible.count - 1
                            ))
                    }
                case .grid:
                    LazyVGrid(
                        columns: [GridItem(.adaptive(minimum: 150), spacing: AmgiSpacing.md)],
                        spacing: AmgiSpacing.md
                    ) {
                        ForEach(rows) { row in
                            DeckGridCardView(
                                data: row,
                                isSelected: row.id == selectedDeckID,
                                onTap: { onTapDeck(row) },
                                onDelete: { Task { await onDeleteDeck(row.id) } },
                                onRename: { onRenameDeck(row) }
                            )
                        }
                    }
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                }
            } header: {
                deckSectionHeader
            } footer: {
                AmgiJustifiedText(
                    "Decks shows the pool of due cards. Today shows what you can study after queue filtering.",
                    style: .caption,
                    color: palette.textSecondary
                )
                .textCase(nil)
            }

            Section {
                workload(rows: rows, estimatedMinutes: estimatedMinutes)
                    .modifier(LibraryCardRow())
            }

            collectionActions
        }
        .modifier(LibraryListChrome(onRefresh: onRefresh))
    }

    private struct VisibleRow: Identifiable {
        let deck: DeckRowViewData
        let depth: Int
        var id: Int64 { deck.id }
    }

    private func visibleRows(_ decks: [DeckRowViewData], depth: Int = 0) -> [VisibleRow] {
        decks.flatMap { deck in
            let row = VisibleRow(deck: deck, depth: depth)
            return expandedDeckIDs.contains(deck.id)
                ? [row] + visibleRows(deck.children, depth: depth + 1)
                : [row]
        }
    }

    private func treeRow(_ item: VisibleRow) -> some View {
        let row = item.deck
        let expanded = expandedDeckIDs.contains(row.id)
        return HStack(spacing: AmgiSpacing.xxs) {
            if row.children.isEmpty {
                Color.clear.frame(width: 36, height: 1).accessibilityHidden(true)
            } else {
                Button {
                    if expanded { expandedDeckIDs.remove(row.id) }
                    else { expandedDeckIDs.insert(row.id) }
                } label: {
                    Image(systemName: expanded ? "chevron.down" : "chevron.forward")
                        .amgiFont(.caption)
                        .foregroundStyle(palette.textSecondary)
                        .frame(width: 36, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(expanded ? "Collapse \(row.name)" : "Expand \(row.name)")
            }
            DeckListRowView(
                data: row,
                isSelected: row.id == selectedDeckID,
                onTap: { onTapDeck(row) },
                onDelete: { Task { await onDeleteDeck(row.id) } },
                onRename: { onRenameDeck(row) }
            )
        }
        .padding(.leading, CGFloat(min(item.depth, 4)) * AmgiSpacing.sm)
    }

    private func workload(rows: [DeckRowViewData], estimatedMinutes: Int?) -> some View {
        let new = rows.reduce(0) { $0 + $1.newCount }
        let learn = rows.reduce(0) { $0 + $1.learnCount }
        let review = rows.reduce(0) { $0 + $1.reviewCount }
        return VStack(alignment: .center, spacing: AmgiSpacing.sm) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: AmgiSpacing.lg) {
                    workloadCount(new, "New", palette.cardStateNew)
                    workloadCount(learn, "Learn", palette.cardStateLearning)
                    workloadCount(review, "Review", palette.cardStateReview)
                }
                VStack(alignment: .center, spacing: AmgiSpacing.xs) {
                    workloadCount(new, "New", palette.cardStateNew)
                    workloadCount(learn, "Learn", palette.cardStateLearning)
                    workloadCount(review, "Review", palette.cardStateReview)
                }
            }
            if let estimatedMinutes {
                let hours = estimatedMinutes / 60
                let minutes = estimatedMinutes % 60
                let estimate = hours > 0 ? "\(hours)h \(minutes)m" : "\(minutes) min"
                Text("Estimated study time · \(estimate)")
                    .amgiFont(.caption)
                    .foregroundStyle(palette.textSecondary)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity, alignment: .center)
        .padding(.vertical, AmgiSpacing.xs)
    }

    private func workloadCount(_ count: Int, _ name: String, _ color: Color) -> some View {
        let clamped = max(0, count)
        let formatted: String
        if clamped > 9999 {
            formatted = ">9999"
        } else {
            let digits = String(clamped)
            formatted = String(repeating: "0", count: max(0, 4 - digits.count)) + digits
        }
        return HStack(spacing: AmgiSpacing.xs) {
            Text(name)
                .amgiFont(.caption)
                .foregroundStyle(palette.textSecondary)
            Text(formatted)
                .amgiFont(.bodyEmphasis, .monospaced)
                .foregroundStyle(count == 0 ? palette.textTertiary : color)
        }
        .fixedSize()
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(name) \(count)")
    }

    @ViewBuilder
    private var collectionActions: some View {
        if let onCollectionAction {
            Section {
                LazyVGrid(
                    columns: Array(repeating: GridItem(.flexible(), spacing: AmgiSpacing.sm),
                                   count: dynamicTypeSize.isAccessibilitySize ? 1 : 2),
                    spacing: AmgiSpacing.sm
                ) {
                    collectionAction("Browse Notes", icon: "doc.text") { onCollectionAction(.browse) }
                    collectionAction("Add Note", icon: "square.and.pencil") { onCollectionAction(.addNote) }
                    collectionAction("New Deck", icon: "rectangle.stack.badge.plus", action: onCreateDeck)
                        .keyboardShortcut("n", modifiers: .command)
                    collectionAction("Import Deck", icon: "square.and.arrow.down") { onCollectionAction(.importDeck) }
                }
                .modifier(LibraryCardRow())
            } header: {
                Text("Collection actions").textCase(nil)
            }
        }
    }

    private func collectionAction(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            AmgiCard(background: .surfaceElevated, cornerRadius: AmgiRadius.inset) {
                VStack(alignment: .leading, spacing: AmgiSpacing.xs) {
                    Image(systemName: icon)
                        .amgiFont(.sectionHeading)
                        .foregroundStyle(palette.accent)
                        .accessibilityHidden(true)
                    Text(title)
                        .amgiFont(.bodyEmphasis)
                        .foregroundStyle(palette.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var deckSectionHeader: some View {
        HStack {
            Spacer()
            Picker("Deck view", selection: $layout) {
                ForEach(DeckLayout.allCases) { option in
                    Label(option.label, systemImage: option.symbol).tag(option)
                }
            }
            .pickerStyle(.segmented)
            .labelStyle(.iconOnly)
            .labelsHidden()
            .frame(width: 96)
        }
        .textCase(nil)
    }
}

private struct LibraryCardRow: ViewModifier {
    func body(content: Content) -> some View {
        content
            .listRowInsets(EdgeInsets(top: AmgiSpacing.xs, leading: 0,
                                     bottom: AmgiSpacing.xs, trailing: 0))
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
    }
}

private struct LibraryListChrome: ViewModifier {
    let onRefresh: () async -> Void

    func body(content: Content) -> some View {
        content
            .libraryListStyle()
            #if os(iOS)
            .contentMargins(.top, AmgiSpacing.xs, for: .scrollContent)
            .contentMargins(.horizontal, AmgiSpacing.screenHorizontal, for: .scrollContent)
            #endif
            .scrollContentBackground(.hidden)
            .amgiPageBackground()
            .refreshable { await onRefresh() }
    }
}

private struct DeckRowChrome: ViewModifier {
    let isSelected: Bool
    let isFirst: Bool
    let isLast: Bool

    @Environment(\.palette) private var palette

    func body(content: Content) -> some View {
        let topRadius: CGFloat = isFirst ? AmgiRadius.inset : 0
        let bottomRadius: CGFloat = isLast ? AmgiRadius.inset : 0
        content
            .listRowInsets(EdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16))
            .listRowBackground(
                UnevenRoundedRectangle(
                    topLeadingRadius: topRadius,
                    bottomLeadingRadius: bottomRadius,
                    bottomTrailingRadius: bottomRadius,
                    topTrailingRadius: topRadius,
                    style: .continuous
                )
                .fill(isSelected ? palette.accentSoft : palette.surfaceElevated)
            )
            .listRowSeparatorTint(palette.separator)
    }
}

extension LibraryListContent: Equatable {
    public static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.state == rhs.state && lhs.selectedDeckID == rhs.selectedDeckID
            && (lhs.onCollectionAction == nil) == (rhs.onCollectionAction == nil)
    }
}

private extension View {
    @ViewBuilder
    func libraryListStyle() -> some View {
        #if os(iOS)
        self.listStyle(.insetGrouped)
        #else
        self
        #endif
    }
}

// MARK: - Previews

#if DEBUG
private extension DeckRowViewData {
    static let sampleKorean = DeckRowViewData(
        id: 1, name: "한국어", fullName: "한국어",
        newCount: 20, learnCount: 93, reviewCount: 74,
        isFiltered: false, subdeckCount: 4
    )
    static let sampleEnglish = DeckRowViewData(
        id: 2, name: "English", fullName: "English",
        newCount: 0, learnCount: 67, reviewCount: 200,
        isFiltered: false, subdeckCount: 0
    )
    static let sampleCS = DeckRowViewData(
        id: 3, name: "ComputerScience", fullName: "ComputerScience",
        newCount: 20, learnCount: 35, reviewCount: 72,
        isFiltered: false, subdeckCount: 0
    )
    static let sampleEspanol = DeckRowViewData(
        id: 4, name: "Español", fullName: "Español",
        newCount: 0, learnCount: 0, reviewCount: 0,
        isFiltered: false, subdeckCount: 0
    )
    static let sampleFiltered = DeckRowViewData(
        id: 5, name: "Hardest cards", fullName: "Hardest cards",
        newCount: 0, learnCount: 0, reviewCount: 24,
        isFiltered: true, subdeckCount: 0
    )
}

#Preview("Loaded — populated") {
    NavigationStack {
        LibraryListContent(
            state: .loaded(
                rows: [.sampleKorean, .sampleEnglish, .sampleCS, .sampleEspanol, .sampleFiltered],
                estimatedMinutes: 80
            ),
            onRefresh: {},
            onTapDeck: { _ in }, onDeleteDeck: { _ in }, onRenameDeck: { _ in }, onCreateDeck: {}
        )
        .navigationTitle("Decks")
    }
    .environment(\.palette, .vividLight)
}

#Preview("Loaded — Minimal palette") {
    NavigationStack {
        LibraryListContent(
            state: .loaded(
                rows: [.sampleKorean, .sampleEnglish, .sampleCS, .sampleEspanol, .sampleFiltered],
                estimatedMinutes: 80
            ),
            onRefresh: {},
            onTapDeck: { _ in }, onDeleteDeck: { _ in }, onRenameDeck: { _ in }, onCreateDeck: {}
        )
        .navigationTitle("Decks")
    }
    .environment(\.palette, ThemeRegistry.shared.palette(id: .minimal, scheme: .light))
}

#Preview("Loaded — zero due") {
    NavigationStack {
        LibraryListContent(
            state: .loaded(
                rows: [.sampleEspanol],
                estimatedMinutes: 0
            ),
            onRefresh: {},
            onTapDeck: { _ in }, onDeleteDeck: { _ in }, onRenameDeck: { _ in }, onCreateDeck: {}
        )
        .navigationTitle("Decks")
    }
    .environment(\.palette, .vividLight)
}

#Preview("Loading") {
    NavigationStack {
        LibraryListContent(
            state: .loading,
            onRefresh: {},
            onTapDeck: { _ in }, onDeleteDeck: { _ in }, onRenameDeck: { _ in }, onCreateDeck: {}
        )
        .navigationTitle("Decks")
    }
    .environment(\.palette, .vividLight)
}

#Preview("Empty") {
    NavigationStack {
        LibraryListContent(
            state: .empty,
            onRefresh: {},
            onTapDeck: { _ in }, onDeleteDeck: { _ in }, onRenameDeck: { _ in }, onCreateDeck: {}
        )
        .navigationTitle("Decks")
    }
    .environment(\.palette, .vividLight)
}
#endif
#endif  // !os(watchOS)
