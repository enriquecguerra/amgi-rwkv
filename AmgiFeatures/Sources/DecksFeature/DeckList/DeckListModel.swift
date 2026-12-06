//
//  DeckListModel.swift
//  DecksFeature
//
//  Created by Vladimir Gusev on 13.06.2026.
//


import OSLog
import UI
import AppCore
import AppShared
import AnkiClients
import AnkiKit
import Dependencies
import Foundation

@Observable
@MainActor
final class DeckListModel {
    var state: LibraryListContent.State = .loading

    @ObservationIgnored @Dependency(\.deckClient) private var deckClient
    @ObservationIgnored @Dependency(\.statsClient) private var statsClient
    @ObservationIgnored @Dependency(\.collectionStore) private var store

    func load() async {
        await AppSignpost.measure("DeckListLoad") { await loadBody() }
    }

    private func loadBody() async {
        let generation = store.generation
        do {
            let tree = try await AppSignpost.measure("DeckTreeFetch") {
                try await store.tree()
            }
            guard !Task.isCancelled, store.generation == generation else { return }
            guard !tree.isEmpty else {
                state = .empty
                return
            }
            let rows = tree.map { DeckListRow(node: $0).viewData }
            // Parent counts already contain their descendants and must be summed once.
            let due = rows.reduce(0) { $0 + $1.totalCount }
            state = .loaded(rows: rows, estimatedMinutes: due == 0 ? 0 : nil)
            guard due > 0 else { return }

            let reviews = try? await statsClient.fetchGraphs("", 7).reviews
            guard !Task.isCancelled, store.generation == generation else { return }
            let estimate = reviews.flatMap { Self.estimateMinutes(due: due, recent: $0) }
            state = .loaded(rows: rows, estimatedMinutes: estimate)
        } catch {
            guard !Task.isCancelled, store.generation == generation else { return }
            Log.decks.error("Error loading decks: \(error)")
            state = .failed(error.localizedDescription)
        }
    }

    func delete(_ id: DeckID) async {
        do {
            let changes = try await deckClient.delete(id)
            store.apply(changes)
        } catch {
            Log.decks.error("Delete failed: \(error)")
            await load()
        }
    }

    static func estimateMinutes(due: Int, recent: ReviewCountsAndTimes) -> Int? {
        func total(_ values: [Int: ReviewCountsAndTimes.Reviews]) -> Int {
            values.values.reduce(0) { $0 + $1.learn + $1.relearn + $1.young + $1.mature + $1.filtered }
        }

        let answers = total(recent.count)
        let milliseconds = total(recent.time)
        guard answers > 0, milliseconds > 0 else { return nil }
        return Int(ceil(Double(due) * Double(milliseconds) / Double(answers) / 60_000))
    }
}
