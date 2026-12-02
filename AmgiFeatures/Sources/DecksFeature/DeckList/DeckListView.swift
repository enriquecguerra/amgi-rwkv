//
//  DeckListView.swift
//  DecksFeature
//
//  Created by Vladimir Gusev on 14.05.2026.
//

package import SwiftUI
import AppShared
import BrowseFeature
import UI
package import AnkiKit
import Dependencies

package struct DeckListView: View {
    @Dependency(\.collectionStore) private var store
    @State private var model: DeckListModel
    @State private var showCreateSheet = false
    @State private var showAddNote = false
    @State private var showBrowse = false
    @State private var renameTarget: DeckRowViewData?
    @State private var pendingDeck: DeckInfo?
    private let onStartReview: (DeckID) -> Void
    private let onImport: () -> Void

    package init(
        onStartReview: @escaping (DeckID) -> Void = { _ in },
        onImport: @escaping () -> Void = {}
    ) {
        self.onStartReview = onStartReview
        self.onImport = onImport
        _model = State(initialValue: DeckListModel())
    }

    /// Preview/test seam.
    init(model: DeckListModel) {
        onStartReview = { _ in }
        onImport = {}
        _model = State(initialValue: model)
    }

    package var body: some View {
        LibraryListContent(
            state: model.state,
            selectedDeckID: pendingDeck?.id.rawValue,
            onRefresh: {
                store.invalidateAll()
                _ = try? await store.tree()
            },
            onStartReview: {
                if let deck = model.firstReviewableDeck() { onStartReview(deck.id) }
            },
            onTapDeck: { row in pendingDeck = row.asDeckInfo },
            onDeleteDeck: { rawID in await model.delete(DeckID(rawID)) },
            onRenameDeck: { row in renameTarget = row },
            onCreateDeck: { showCreateSheet = true },
            onCollectionAction: { action in
                switch action {
                case .browse: showBrowse = true
                case .addNote: showAddNote = true
                case .importDeck: onImport()
                }
            }
        )
        .equatable()
        .navigationTitle("Decks")
        .navigationDestination(isPresented: $showBrowse) {
            BrowseView()
        }
        .navigationDestination(item: $pendingDeck) { deck in
            DeckDetailView(deck: deck, onStartReview: onStartReview)
        }
        .sheet(isPresented: $showCreateSheet) {
            CreateDeckSheet {
                showCreateSheet = false
            }
        }
        .sheet(isPresented: $showAddNote) {
            AddNoteView {}
        }
        .sheet(item: $renameTarget) { row in
            RenameDeckSheet(deckId: DeckID(row.id), currentName: row.fullName) {
                renameTarget = nil
            }
        }
        .task(id: store.generation) { await model.load() }
    }
}
