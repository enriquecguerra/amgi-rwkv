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
    @ObservationIgnored @Dependency(\.statsClient) private var statsClient

    func load() async {
        do {
            let tree = try await store.tree()
            guard !tree.isEmpty else {
                contentState = .empty
                return
            }

            let deckRows = Self.dueBranches(tree)

            // Parent counts already include their subdecks and apply the
            // parent's limits. Use top-level counts for the Today summary.
            let dueTopLevelDecks = tree.filter { $0.counts.total > 0 }
            let counts = dueTopLevelDecks.reduce(into: DeckCounts.zero) { total, deck in
                total.newCount += deck.counts.newCount
                total.learnCount += deck.counts.learnCount
                total.reviewCount += deck.counts.reviewCount
            }
            let deckCount = dueTopLevelDecks.count

            // Build the subtitle from the weekday and the top-level deck count.
            let weekday = Date().formatted(.dateTime.weekday(.wide))
            let subtitleLabel: String
            if deckCount == 0 {
                subtitleLabel = weekday
            } else {
                subtitleLabel = "\(weekday) · \(deckCount) deck\(deckCount == 1 ? "" : "s") due"
            }

            let today = try? await statsClient.fetchGraphs("", 1).today
            guard !Task.isCancelled else { return }

            let summary = StudySummaryData(
                totalDue: counts.total,
                newCount: counts.newCount,
                learnCount: counts.learnCount,
                reviewCount: counts.reviewCount,
                subtitleLabel: subtitleLabel,
                deckCount: deckCount,
                reviewedToday: today?.answerCount
            )

            contentState = .loaded(summary: summary, decks: deckRows)
        } catch {
            Log.decks.error("Error loading: \(error)")
            contentState = .empty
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
