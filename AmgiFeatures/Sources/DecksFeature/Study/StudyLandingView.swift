//
//  StudyLandingView.swift
//  DecksFeature
//
//  Created by Vladimir Gusev on 15.05.2026.
//

package import SwiftUI
import AppCore
import AppShared
import UI
package import AnkiKit
import Dependencies

package struct StudyLandingView: View {
    /// Called when the user taps a deck row or "Begin Session".
    let onSelectDeck: (DeckID) -> Void

    package init(onSelectDeck: @escaping (DeckID) -> Void) {
        self.onSelectDeck = onSelectDeck
    }

    @Dependency(\.collectionStore) private var store
    @State private var model = StudyLandingModel()
    @AppStorage(StudyPresentationPreferences.todayLayoutKey)
    private var todayLayout = StudyPresentationPreferences.TodayLayout.ring
    @AppStorage(StudyPresentationPreferences.todayCountKey)
    private var todayCount = StudyPresentationPreferences.TodayCount.filtered

    package var body: some View {
        StudyLandingContent(
            state: model.contentState,
            layout: contentLayout,
            unfilteredSummary: todayCount == .unfiltered ? model.unfilteredSummary : nil,
            showsLogo: true,
            cardStreak: model.streak,
            cardLast14Days: model.last14Days,
            onBeginSession: beginSession,
            onSelectDeck: { id in onSelectDeck(DeckID(id)) },
            onRefresh: {
                store.invalidateAll()
                await load()
            }
        )
        .navigationTitle(todayLayout == .focus ? "" : "Today")
        .navigationBarTitleDisplayMode(todayLayout == .focus ? .inline : .automatic)
        // Keyed on the store's generation: any Invalidation re-runs the
        // load; `.task` cancels itself on disappear.
        .task(id: "\(store.generation)/\(todayCount.rawValue)/\(todayLayout.rawValue)") {
            await load()
        }
    }

    private var contentLayout: StudyLandingContent.SummaryLayout {
        switch todayLayout {
        case .ring: .ring
        case .card: .card
        case .focus: .focus
        }
    }

    private func load() async {
        await model.load(
            includeUnfiltered: todayCount == .unfiltered && todayLayout != .focus,
            includeActivity: todayLayout == .card
        )
    }

    private func beginSession() {
        guard case .loaded(_, let decks) = model.contentState, let first = decks.first else { return }
        onSelectDeck(DeckID(first.id))
    }
}
