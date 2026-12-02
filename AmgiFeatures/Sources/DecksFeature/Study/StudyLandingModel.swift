//
//  StudyLandingModel.swift
//  DecksFeature
//
//  Created by Vladimir Gusev on 15.05.2026.
//

import OSLog
import AppCore
import AppShared
import UI
import AnkiClients
import AnkiKit
import Dependencies
import Foundation
import Observation

@Observable
@MainActor
final class StudyLandingModel {
    var contentState: StudyLandingContent.State = .loading
    @ObservationIgnored @Dependency(\.collectionStore) private var store
    @ObservationIgnored @Dependency(\.deckClient) private var deckClient
    @ObservationIgnored @Dependency(\.statsClient) private var statsClient
    private var loadRevision = 0

    func load() async {
        loadRevision += 1
        let revision = loadRevision
        let generation = store.generation
        do {
            let tree = try await deckClient.fetchStudyTree()
            guard !Task.isCancelled, revision == loadRevision, store.generation == generation else { return }
            guard !tree.isEmpty else {
                contentState = .empty
                return
            }

            // Each top-level queue includes its descendants. An independently
            // opened subdeck is a different scope, never added to the total.
            let dueTopLevelDecks = tree.filter { $0.counts.total > 0 }
            let deckRows = Self.dueBranches(dueTopLevelDecks)
            let counts = dueTopLevelDecks.reduce(into: DeckCounts.zero) { total, deck in
                total.newCount += deck.counts.newCount
                total.learnCount += deck.counts.learnCount
                total.reviewCount += deck.counts.reviewCount
            }
            let deckCount = dueTopLevelDecks.count

            let today = try? await statsClient.fetchGraphs("", 1).today
            guard !Task.isCancelled, revision == loadRevision, store.generation == generation else { return }

            let summary = StudySummaryData(
                totalDue: counts.total,
                newCount: counts.newCount,
                learnCount: counts.learnCount,
                reviewCount: counts.reviewCount,
                deckCount: deckCount,
                reviewedToday: today?.answerCount
            )

            contentState = .loaded(summary: summary, decks: deckRows)
        } catch {
            guard !Task.isCancelled, revision == loadRevision, store.generation == generation else { return }
            Log.decks.error("Error loading: \(error)")
            contentState = .failed
        }
    }

    private static func dueBranches(_ decks: [DeckTreeNode]) -> [StudyDeckRowData] {
        decks.compactMap { deck in
            let children = dueBranches(deck.children)
            guard deck.counts.total > 0 || !children.isEmpty else { return nil }
            return StudyDeckRowData(
                id: deck.id.rawValue,
                name: deck.name,
                totalDue: deck.counts.total,
                newCount: deck.counts.newCount,
                learnCount: deck.counts.learnCount,
                reviewCount: deck.counts.reviewCount,
                isFiltered: deck.isFiltered,
                children: children
            )
        }
        .sorted { $0.totalDue > $1.totalDue }
    }
}
