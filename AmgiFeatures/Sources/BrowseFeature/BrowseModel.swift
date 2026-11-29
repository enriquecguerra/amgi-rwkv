//
//  BrowseModel.swift
//  BrowseFeature
//
//  Created by Vladimir Gusev on 22.06.2026.
//

import AppCore
import AnkiClients
import AnkiBackend
import AnkiKit
import AnkiServices
import Dependencies
import Foundation
import OSLog

/// Data state + load/search/mutation logic for the Browse screen. Mirrors
/// `DeckListModel`: the View owns navigation, sheets, selection, and the
/// toolbar, while the model owns I/O, paging, and query assembly so that
/// logic is testable in isolation and the View stays a thin presentation
/// wiring layer.
@Observable
@MainActor
final class BrowseModel {
    var searchText = ""
    /// Surfaced when a batch mutation partially or wholly fails.
    var errorMessage: String?
    private var resultIDs: [NoteID] = []
    private var offset = 0
    private var searchGeneration = 0
    private var loadedQuery: String?
    var notes: [NoteRecord] = [] { didSet { resort() } }
    var allDecks: [DeckInfo] = []
    /// The top-level parent deck selected (stays set even when drilling into subdecks).
    var parentDeck: DeckInfo?
    /// The actual deck filter applied (could be parent or a subdeck).
    var activeDeck: DeckInfo?
    var isLoading = false
    /// True when the last search threw, so the empty state can say "search
    /// failed" rather than "no results".
    private(set) var searchFailed = false
    var hasMorePages = true
    var allTags: [String] = []
    var activeTag: String?
    var sortOrder: BrowseSortOrder = .dateDesc {
        didSet { resort() }
    }
    var notetypeNames: [NotetypeID: String] = [:] {
        didSet { if sortOrder == .templateAsc { resort() } }
    }

    /// First card of each note, resolved lazily by the row context menu.
    /// Cached here rather than in per-row `@State` so a row scrolling out and
    /// back doesn't re-issue the backend lookup.
    ///
    /// `@ObservationIgnored` on purpose: rows hold the resolved value in their
    /// own `@State` and reach this only through `firstCardID(for:)`. Observed,
    /// one row's entry landing would invalidate the menu button of every other
    /// row reading the dictionary — N writes fanning out to N rows on a scroll.
    @ObservationIgnored private var firstCardIDs: [NoteID: CardID] = [:]

    private let pageSize = 50

    @ObservationIgnored @Dependency(\.noteClient) private var noteClient
    @ObservationIgnored @Dependency(\.notesService) private var notesService
    @ObservationIgnored @Dependency(\.deckClient) private var deckClient
    @ObservationIgnored @Dependency(\.cardClient) private var cardClient
    @ObservationIgnored @Dependency(\.tagClient) private var tagClient
    @ObservationIgnored @Dependency(\.notetypesService) private var notetypesService

    // MARK: - Derived

    /// Stored, not computed: `body` reads this on every pass, and a computed
    /// property would re-sort the loaded page on every view update.
    private(set) var sortedNotes: [NoteRecord] = []

    private func resort() {
        switch sortOrder {
        case .dateDesc:
            sortedNotes = notes.sorted { $0.mod > $1.mod }
        case .titleAsc:
            sortedNotes = notes.sorted {
                $0.sfld.localizedCaseInsensitiveCompare($1.sfld) == .orderedAscending
            }
        case .templateAsc:
            sortedNotes = notes.sorted { (notetypeNames[$0.mid] ?? "") < (notetypeNames[$1.mid] ?? "") }
        }
    }

    var topLevelDecks: [DeckInfo] {
        allDecks.filter { !$0.name.contains("::") }
    }

    /// Direct children of the parent deck (shown as the second filter row).
    var childDecks: [DeckInfo] {
        guard let parent = parentDeck else { return [] }
        let prefix = parent.name + "::"
        return allDecks.filter { deck in
            guard deck.name.hasPrefix(prefix) else { return false }
            let remainder = deck.name.dropFirst(prefix.count)
            return !remainder.contains("::")
        }
    }

    // MARK: - Loading

    /// Everything the screen needs that isn't the note list itself. The list is
    /// driven separately by `.task(id: searchQuery)`, which also covers the
    /// first load — searching here too would issue the same query twice.
    func loadInitial() async {
        await loadDecks()
        allTags = Array(Set((try? await tagClient.getAllTags()) ?? [])).sorted()
        let notetypes = notetypesService
        if let pairs = try? await backendOffload({ try notetypes.getNotetypeNames() }) {
            notetypeNames = Dictionary(pairs.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })
        }
    }

    func loadDecks() async {
        do {
            allDecks = try await deckClient.fetchAll()
        } catch {
            allDecks = []
        }
    }

    /// The full query the note list reflects. Drive `performSearch` from
    /// `.task(id: searchQuery)` so a change cancels the in-flight search
    /// instead of racing it.
    var searchQuery: String { buildQuery() }

    /// Runs the current query after a debounce.
    ///
    /// Both waits are cancellation points, and that is what makes this safe to
    /// re-enter: driven from `.task(id:)`, a superseded call is cancelled
    /// either during the sleep (so it never hits the backend) or before it can
    /// write results. Without those guards, typing "hello" issued five
    /// searches and the list showed whichever *returned* last.
    func performSearch(debounce: Duration = .milliseconds(250)) async {
        if debounce > .zero {
            try? await Task.sleep(for: debounce)
            guard !Task.isCancelled else { return }
        }

        searchGeneration += 1
        let generation = searchGeneration
        let query = buildQuery()
        let service = notesService
        loadedQuery = nil
        offset = 0
        resultIDs = []
        searchFailed = false
        hasMorePages = false
        errorMessage = nil
        guard !query.isEmpty else {
            notes = []
            isLoading = false
            return
        }

        isLoading = true
        defer { if searchGeneration == generation { isLoading = false } }
        do {
            let ids = try await backendOffload {
                var seen = Set<NoteID>()
                return try service.searchNoteIds(query).filter { seen.insert($0).inserted }
            }
            guard !Task.isCancelled, generation == searchGeneration, query == buildQuery() else { return }
            let batch = Array(ids.prefix(pageSize))
            let page = try await fetchPage(batch)
            guard !Task.isCancelled, generation == searchGeneration, query == buildQuery() else { return }
            resultIDs = ids
            notes = page
            hasMorePages = pageSize < resultIDs.count
            loadedQuery = query
        } catch {
            guard !Task.isCancelled, generation == searchGeneration, query == buildQuery() else { return }
            notes = []
            searchFailed = true
        }
    }

    var hasPreviousPage: Bool { offset > 0 }
    var pageNumber: Int { offset / pageSize + 1 }

    func loadNextPage() async {
        if hasMorePages { await loadPage(at: offset + pageSize) }
    }

    func loadPreviousPage() async {
        if hasPreviousPage { await loadPage(at: max(0, offset - pageSize)) }
    }

    private func loadPage(at nextOffset: Int) async {
        guard !isLoading, let loadedQuery, loadedQuery == buildQuery() else { return }
        let generation = searchGeneration
        let batch = Array(resultIDs.dropFirst(nextOffset).prefix(pageSize))
        isLoading = true
        defer { if searchGeneration == generation { isLoading = false } }
        do {
            let page = try await fetchPage(batch)
            guard !Task.isCancelled, searchGeneration == generation, loadedQuery == buildQuery() else { return }
            offset = nextOffset
            notes = page
            hasMorePages = offset + pageSize < resultIDs.count
        } catch {
            guard !Task.isCancelled, searchGeneration == generation, loadedQuery == buildQuery() else { return }
            errorMessage = "Couldn't load that page. Please try again."
        }
    }

    private func fetchPage(_ ids: [NoteID]) async throws -> [NoteRecord] {
        let service = notesService
        return try await backendOffload {
            try ids.map { id in
                try Task.checkCancellation()
                return try autoreleasepool { try service.getNote(id) }
            }
        }
    }

    /// Resolves (once) the first card of a note, for the row context menu.
    /// Returns the cached value when it's already known, so a row scrolling
    /// out and back doesn't re-issue the lookup.
    func firstCardID(for noteId: NoteID) async -> CardID? {
        if let cached = firstCardIDs[noteId] { return cached }
        guard let cardId = (try? await cardClient.fetchByNote(noteId))?.first?.id else {
            return nil
        }
        firstCardIDs[noteId] = cardId
        return cardId
    }

    // MARK: - Mutations

    func delete(_ id: NoteID) async {
        await runBatch("delete", over: [id]) { try await self.noteClient.delete($0) }
    }

    func suspendSelected(_ noteIDs: Set<NoteID>) async {
        let cardIDs = await collectCardIDs(for: noteIDs)
        await runBatch("suspend", over: cardIDs) { try await self.cardClient.suspend($0) }
    }

    func flagSelected(_ noteIDs: Set<NoteID>, value: UInt32) async {
        let cardIDs = await collectCardIDs(for: noteIDs)
        await runBatch("flag", over: cardIDs) { try await self.cardClient.flag($0, value) }
    }

    func deleteSelected(_ noteIDs: Set<NoteID>) async {
        await runBatch("delete", over: Array(noteIDs)) { try await self.noteClient.delete($0) }
    }

    /// Applies `work` to every id, counting failures rather than discarding
    /// them. These were `try?` per item, so in a multi-select batch an
    /// arbitrary subset could fail with zero feedback — the user believed
    /// 100 notes were deleted when some were not.
    private func runBatch<ID>(
        _ verb: String,
        over ids: [ID],
        _ work: (ID) async throws -> Void
    ) async {
        var failures = 0
        var firstError: String?
        for id in ids {
            do {
                try await work(id)
            } catch {
                failures += 1
                if firstError == nil { firstError = error.localizedDescription }
                Log.browse.error("Batch \(verb) failed for one item: \(error)")
            }
        }
        if failures > 0 {
            errorMessage = failures == ids.count
                ? "Couldn't \(verb) \(failures == 1 ? "that item" : "those \(failures) items"): \(firstError ?? "unknown error")"
                : "\(failures) of \(ids.count) items couldn't be \(verb)d: \(firstError ?? "unknown error")"
        }
        await performSearch()
    }

    // MARK: - Query

    func buildQuery() -> String {
        var parts: [String] = []
        if let deck = activeDeck {
            parts.append(DeckSearch.term(deck.name))
        }
        if let tag = activeTag {
            parts.append("tag:\"\(tag)\"")
        }
        let trimmed = searchText.trimmingCharacters(in: .whitespaces)
        if !trimmed.isEmpty {
            parts.append(trimmed)
        }
        return parts.joined(separator: " ")
    }

    private func collectCardIDs(for noteIDs: Set<NoteID>) async -> [CardID] {
        var result: [CardID] = []
        result.reserveCapacity(noteIDs.count)
        let cardClient = cardClient
        for nid in noteIDs {
            if let cards = try? await cardClient.fetchByNote(nid) {
                result.append(contentsOf: cards.map(\.id))
            }
        }
        return result
    }
}
