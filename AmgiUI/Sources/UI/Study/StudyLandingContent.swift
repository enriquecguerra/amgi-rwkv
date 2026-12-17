//
//  StudyLandingContent.swift
//  UI
//
//  Created by Vladimir Gusev on 15.05.2026.
//

public import SwiftUI
import Theme

/// Pure rendering surface for the Study landing screen. Owns no I/O.
/// The container in the app target loads data and maps it to the
/// single `State` value passed here.
public struct StudyLandingContent: View {
    public enum State: Equatable, Sendable {
        case loading
        case empty
        case failed
        case loaded(
            summary: StudySummaryData,
            decks: [StudyDeckRowData]
        )
    }

    public enum SummaryLayout: Sendable {
        case ring
        case card
        /// The logo and a start button, with no counts, progress or deck list.
        case focus
    }

    let state: State
    let layout: SummaryLayout
    let unfilteredSummary: StudySummaryData?
    let showsLogo: Bool
    let cardStreak: Int
    let cardLast14Days: [Int]?
    let onBeginSession: () -> Void
    let onSelectDeck: (Int64) -> Void
    let onRefresh: () async -> Void

    @Environment(\.palette) private var palette
    @SwiftUI.State private var collapsedTopLevelDeckIDs: Set<Int64> = []
    @SwiftUI.State private var expandedNestedDeckIDs: Set<Int64> = []
    @Environment(\.amgiThemeID) private var themeID
    @Environment(\.colorScheme) private var colorScheme
    private let sessionButtonSpacing = AmgiSpacing.xl + AmgiSpacing.xs

    public init(
        state: State,
        layout: SummaryLayout = .ring,
        unfilteredSummary: StudySummaryData? = nil,
        showsLogo: Bool = false,
        cardStreak: Int = 0,
        cardLast14Days: [Int]? = nil,
        onBeginSession: @escaping () -> Void,
        onSelectDeck: @escaping (Int64) -> Void,
        onRefresh: @escaping () async -> Void
    ) {
        self.state = state
        self.layout = layout
        self.unfilteredSummary = unfilteredSummary
        self.showsLogo = showsLogo
        self.cardStreak = cardStreak
        self.cardLast14Days = cardLast14Days
        self.onBeginSession = onBeginSession
        self.onSelectDeck = onSelectDeck
        self.onRefresh = onRefresh
    }

    public var body: some View {
        switch state {
        case .loading:
            loadingView
        case .empty:
            emptyView
        case .failed:
            ContentUnavailableView {
                Label("Couldn’t check what’s due", systemImage: "exclamationmark.triangle")
            } description: {
                EmptyView()
            } actions: {
                Button("Try Again") { Task { await onRefresh() } }
            }
        case let .loaded(summary, decks):
            if layout == .focus {
                focusScrollView(canStart: summary.totalDue > 0)
            } else {
                loadedScrollView(summary: summary, decks: decks)
            }
        }
    }

    // MARK: - Loading

    private var loadingView: some View {
        ProgressView()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Empty

    private var emptyView: some View {
        ContentUnavailableView(
            "No decks yet",
            systemImage: "graduationcap",
            description: Text("Add an Anki deck to get started.")
        )
    }

    // MARK: - Focus

    /// Fills the visible page: the logo sits in the middle of the open space
    /// and the button rests above the tab bar. Still scrolls, so pull to
    /// refresh works. Never shows or announces a number.
    private func focusScrollView(canStart: Bool) -> some View {
        ScrollView {
            VStack(spacing: 0) {
                Spacer(minLength: AmgiSpacing.lg)
                Image("AmgiTodayMark", bundle: .main)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: 240, maxHeight: 154)
                    .background {
                        RadialGradient(
                            colors: [palette.accent.opacity(0.22), palette.accent.opacity(0)],
                            center: .center,
                            startRadius: 0,
                            endRadius: 210
                        )
                        .frame(width: 420, height: 420)
                        .allowsHitTesting(false)
                    }
                    .accessibilityHidden(true)
                Spacer(minLength: AmgiSpacing.lg)
                beginButton(canStart: canStart, title: "Begin Session")
                    .frame(maxWidth: 520)
                    .padding(.bottom, AmgiSpacing.xxl)
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, AmgiSpacing.screenHorizontal)
            .containerRelativeFrame(.vertical) { height, _ in max(height, 240) }
        }
        .amgiPageBackground()
        .refreshable { await onRefresh() }
    }

    // MARK: - Loaded scroll view (whole page scrolls, no pinned hero)

    private func loadedScrollView(
        summary: StudySummaryData,
        decks: [StudyDeckRowData]
    ) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                dueSummary(summary)
                    // The ring's stroke extends past its frame, so it needs more
                    // room under the page title than the card does.
                    .padding(.top, layout == .card ? AmgiSpacing.sm : AmgiSpacing.xxl)
                // The Due Today card carries its own start button.
                if layout != .card {
                    beginButton(
                        canStart: summary.totalDue > 0,
                        title: "Begin Session · \(summary.totalDue) cards"
                    )
                        .padding(.top, sessionButtonSpacing)
                }
                upNextSection(decks: decks)
                    .padding(.top, sessionButtonSpacing)
                if showsLogo {
                    Image("AmgiTodayMark", bundle: .main)
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: 112, maxHeight: 80)
                        .frame(maxWidth: .infinity)
                        .padding(.top, AmgiSpacing.xxl + AmgiSpacing.xl)
                        .accessibilityHidden(true)
                }
            }
            .padding(.horizontal, AmgiSpacing.screenHorizontal)
            .padding(.bottom, 24)
        }
        .amgiPageBackground()
        .refreshable { await onRefresh() }
    }

    // MARK: - Ring (scrolls with page)

    @ViewBuilder
    private func dueSummary(_ queue: StudySummaryData) -> some View {
        let summary = unfilteredSummary ?? queue
        let isPool = unfilteredSummary != nil
        if layout == .card {
            // The original Due Today card from Decks (removed there in F03).
            LibraryHeroCard(
                data: HeroData(
                    totalDue: summary.totalDue,
                    deckCount: summary.deckCount,
                    streak: cardStreak,
                    last14Days: cardLast14Days
                ),
                isUnfiltered: isPool,
                canStart: queue.totalDue > 0,
                onStartReview: onBeginSession
            )
        } else {
            StudyDueRing(summary: summary, isUnfiltered: isPool)
                .frame(maxWidth: .infinity)
        }
    }

    // MARK: - Begin button

    private func beginButton(canStart: Bool, title: String) -> some View {
        Button(action: onBeginSession) {
            HStack(spacing: 8) {
                Image(systemName: "play.fill")
                    .font(.system(size: 14, weight: .bold))
                Text(canStart ? title : "Nothing due")
                    .amgiFont(.body)
                    .bold()
            }
            .foregroundStyle(canStart ? .white : palette.textSecondary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(
                canStart ? studyButtonFill : palette.accentSoft,
                in: RoundedRectangle(cornerRadius: AmgiRadius.control, style: .continuous)
            )
        }
        .buttonStyle(.pressScale)
        .disabled(!canStart)
        .animation(AmgiMotion.standard, value: title)
    }

    private var studyButtonFill: Color {
        palette.filledActionBackground(themeID: themeID, scheme: colorScheme)
    }

    // MARK: - Up Next

    @ViewBuilder
    private func upNextSection(decks: [StudyDeckRowData]) -> some View {
        let rows = visibleRows(in: decks)
        if !rows.isEmpty {
            VStack(alignment: .leading, spacing: 0) {
                sectionHeader("Up Next")
                    .padding(.bottom, 4)
                // A grouped list, so it uses the same outline-free shape as Settings.
                AmgiCard(
                    background: .surface,
                    cornerRadius: AmgiRadius.groupedSection,
                    contentInsets: EdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 0),
                    showsOutline: false
                ) {
                    VStack(spacing: 0) {
                        ForEach(rows) { row in
                            deckRow(row)
                            if row.id != rows.last?.id {
                                Divider()
                                    .padding(.leading, AmgiSpacing.lg)
                            }
                        }
                    }
                }
            }
        }
    }

    private struct VisibleDeck: Identifiable {
        let deck: StudyDeckRowData
        let depth: Int
        var id: Int64 { deck.id }
    }

    private func isExpanded(_ row: VisibleDeck) -> Bool {
        row.depth == 0
            ? !collapsedTopLevelDeckIDs.contains(row.id)
            : expandedNestedDeckIDs.contains(row.id)
    }

    private func toggleExpanded(_ row: VisibleDeck) {
        if row.depth == 0 {
            if collapsedTopLevelDeckIDs.contains(row.id) {
                collapsedTopLevelDeckIDs.remove(row.id)
            } else {
                collapsedTopLevelDeckIDs.insert(row.id)
            }
        } else if expandedNestedDeckIDs.contains(row.id) {
            expandedNestedDeckIDs.remove(row.id)
        } else {
            expandedNestedDeckIDs.insert(row.id)
        }
    }

    private func visibleRows(in decks: [StudyDeckRowData], depth: Int = 0) -> [VisibleDeck] {
        decks.flatMap { deck in
            let row = VisibleDeck(deck: deck, depth: depth)
            guard !deck.children.isEmpty, isExpanded(row) else { return [row] }
            return [row] + visibleRows(in: deck.children, depth: depth + 1)
        }
    }

    private func deckRow(_ row: VisibleDeck) -> some View {
        let deck = row.deck
        let expanded = isExpanded(row)
        return HStack(spacing: 0) {
            if deck.children.isEmpty {
                Color.clear.frame(width: 44, height: 1)
                    .accessibilityHidden(true)
            } else {
                Button {
                    toggleExpanded(row)
                } label: {
                    Image(systemName: expanded ? "chevron.down" : "chevron.forward")
                        .amgiFont(.caption)
                        .foregroundStyle(palette.textSecondary)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(expanded ? "Collapse \(deck.name)" : "Expand \(deck.name)")
            }
            StudyDeckRow(data: deck, depth: row.depth) { onSelectDeck(deck.id) }
                .disabled(deck.totalDue == 0)
        }
        .padding(.leading, CGFloat(min(row.depth, 4)) * AmgiSpacing.sm)
        .padding(.trailing, AmgiSpacing.md)
    }

    // MARK: - Helpers

    private func sectionHeader(_ title: String) -> some View {
        Text(title)
            .amgiFont(.sectionHeading)
            .foregroundStyle(palette.textPrimary)
            .padding(.bottom, 8)
    }
}

// MARK: - Previews

#if DEBUG

private let busySummary = StudySummaryData(
    totalDue: 55,
    newCount: 25,
    learnCount: 17,
    reviewCount: 13,
    deckCount: 3
)

private let busyDecks: [StudyDeckRowData] = [
    StudyDeckRowData(id: 1, name: "한국어 · Vocab Typing", totalDue: 25,
                     newCount: 10, learnCount: 8, reviewCount: 7, isFiltered: false),
    StudyDeckRowData(id: 2, name: "ComputerScience", totalDue: 17,
                     newCount: 8, learnCount: 5, reviewCount: 4, isFiltered: false),
    StudyDeckRowData(id: 3, name: "Français", totalDue: 13,
                     newCount: 7, learnCount: 4, reviewCount: 2, isFiltered: false),
]

#Preview("Busy day") {
    NavigationStack {
        StudyLandingContent(
            state: .loaded(summary: busySummary, decks: busyDecks),
            onBeginSession: {},
            onSelectDeck: { _ in },
            onRefresh: {}
        )
    }
    .environment(\.palette, .vividLight)
}

#Preview("Focus") {
    NavigationStack {
        StudyLandingContent(
            state: .loaded(summary: busySummary, decks: busyDecks),
            layout: .focus,
            onBeginSession: {},
            onSelectDeck: { _ in },
            onRefresh: {}
        )
    }
    .environment(\.palette, .vividLight)
}

#Preview("All done") {
    NavigationStack {
        StudyLandingContent(
            state: .loaded(
                summary: StudySummaryData(
                    totalDue: 0, newCount: 0, learnCount: 0, reviewCount: 0,
                    deckCount: 0
                ),
                decks: []
            ),
            onBeginSession: {},
            onSelectDeck: { _ in },
            onRefresh: {}
        )
    }
    .environment(\.palette, .vividLight)
}

#Preview("Loading") {
    NavigationStack {
        StudyLandingContent(
            state: .loading,
            onBeginSession: {},
            onSelectDeck: { _ in },
            onRefresh: {}
        )
    }
    .environment(\.palette, .vividLight)
}

#Preview("Empty") {
    NavigationStack {
        StudyLandingContent(
            state: .empty,
            onBeginSession: {},
            onSelectDeck: { _ in },
            onRefresh: {}
        )
    }
    .environment(\.palette, .vividLight)
}
#endif
