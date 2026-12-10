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
    private(set) var unfilteredSummary: StudySummaryData?
    /// Due Today card activity. Kept across reloads so a refresh does not
    /// flash placeholders over numbers that are still on screen.
    private(set) var streak = 0
    private(set) var last14Days: [Int]?
    @ObservationIgnored @Dependency(\.collectionStore) private var store
    @ObservationIgnored @Dependency(\.deckClient) private var deckClient
    @ObservationIgnored @Dependency(\.statsClient) private var statsClient
    private var loadRevision = 0
    static let activityWindow = 365

    func load(includeUnfiltered: Bool = false, includeActivity: Bool = false) async {
        loadRevision += 1
        let revision = loadRevision
        let generation = store.generation
        do {
            let tree = try await deckClient.fetchStudyTree()
            guard !Task.isCancelled, revision == loadRevision, store.generation == generation else { return }
            guard !tree.isEmpty else {
                unfilteredSummary = nil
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
            let pool = includeUnfiltered ? (try? await store.tree()) : nil
            guard !Task.isCancelled, revision == loadRevision, store.generation == generation else { return }
            unfilteredSummary = pool.map { Self.poolSummary($0, reviewedToday: today?.answerCount) }

            let summary = StudySummaryData(
                totalDue: counts.total,
                newCount: counts.newCount,
                learnCount: counts.learnCount,
                reviewCount: counts.reviewCount,
                deckCount: deckCount,
                reviewedToday: today?.answerCount
            )

            contentState = .loaded(summary: summary, decks: deckRows)

            // Rows first, then the year of history behind the streak and sparkline.
            guard includeActivity else { return }
            let reviews = try? await statsClient.fetchGraphs("", Self.activityWindow).reviews.count
            guard !Task.isCancelled, revision == loadRevision, store.generation == generation,
                  let reviews else { return }
            streak = StreakCalculator.streak(reviews: reviews, window: Self.activityWindow)
            last14Days = StreakCalculator.lastNDaysTotals(reviews: reviews, days: 14)
        } catch {
            guard !Task.isCancelled, revision == loadRevision, store.generation == generation else { return }
            Log.decks.error("Error loading: \(error)")
            unfilteredSummary = nil
            contentState = .failed
        }
    }

    private static func poolSummary(_ tree: [DeckTreeNode], reviewedToday: Int?) -> StudySummaryData {
        let counts = tree.reduce(into: DeckCounts.zero) { total, deck in
            total.newCount += deck.counts.newCount
            total.learnCount += deck.counts.learnCount
            total.reviewCount += deck.counts.reviewCount
        }
        return StudySummaryData(
            totalDue: counts.total,
            newCount: counts.newCount,
            learnCount: counts.learnCount,
            reviewCount: counts.reviewCount,
            deckCount: tree.count { $0.counts.total > 0 },
            reviewedToday: reviewedToday
        )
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
