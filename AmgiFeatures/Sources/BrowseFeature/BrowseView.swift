//
//  BrowseView.swift
//  BrowseFeature
//
//  Created by Vladimir Gusev on 27.03.2026.
//

package import SwiftUI
import AmgiCardWeb
import AppShared
import AnkiKit
import Theme
import SwiftUINavigation

enum BrowseSortOrder: String, CaseIterable, Sendable {
    case dateDesc = "Date (newest)"
    case titleAsc = "Title (A→Z)"
    case templateAsc = "Type (A→Z)"
}

/// Browse container: owns navigation, sheets, selection, and the toolbar,
/// and drives a `BrowseModel` for load/search/paging + note mutations.
/// Rendering is delegated to `BrowseContent`; the model owns all I/O so the
/// View is thin presentation wiring with no direct engine access.
package struct BrowseView: View {
    @State private var model: BrowseModel
    @State private var selectionState = BrowseSelectionState()
    @State private var destination: BrowseDestination?
    @State private var pendingTool: BrowseTool?
    @FocusState private var searchFocused: Bool

    package init() {
        _model = State(initialValue: BrowseModel())
    }

    /// Seeded init for previews and tests — `BrowseModel` stays package-internal
    /// so the target's public surface is the four entry views, nothing more.
    init(model: BrowseModel) {
        _model = State(initialValue: model)
    }

    // The body is split into small layered computed views: a single chained
    // expression here blows past the Swift type-checker's time budget, so each
    // layer applies only a few modifiers.
    package var body: some View {
        @Bindable var model = model
        decoratedContent
            .searchable(text: $model.searchText, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search notes...")
            .modifier(BrowseSearchFocusModifier(isFocused: $searchFocused))
            .task { await model.loadInitial() }
            // Keyed on the assembled query so text and deck changes
            // restart one search — SwiftUI cancels the previous run, which is
            // what debounces the typing and keeps a stale result from landing.
            .task(id: model.searchQuery) { await model.performSearch() }
            .sensoryFeedback(trigger: selectionState.isSelectMode) { _, entered in
                entered ? .selection : nil
            }
    }

    private var decoratedContent: some View {
        dialogContent
            .navigationTitle("Browse")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbarContent }
            .navigationDestination(item: $pendingTool) { tool in
                switch tool {
                case .duplicates: DuplicatesView()
                }
            }
    }

    private var dialogContent: some View {
        sheetContent
            .confirmationDialog(
                "Delete this note?",
                isPresented: Binding($destination.deleteNote),
                presenting: pendingSwipeDelete
            ) { note in
                Button("Delete", role: .destructive) {
                    Task { await model.delete(note.id) }
                }
                Button("Cancel", role: .cancel) {}
            } message: { _ in
                Text("This action cannot be undone.")
            }
            .confirmationDialog(
                "Delete \(selectionState.count) note\(selectionState.count == 1 ? "" : "s")?",
                isPresented: $destination.deleteSelected
            ) {
                Button("Delete", role: .destructive) {
                    deleteSelected()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This action cannot be undone.")
            }
    }

    private var pendingSwipeDelete: NoteRecord? {
        if case .deleteNote(let note) = destination { return note }
        return nil
    }

    private var sheetContent: some View {
        BrowseContent(
            model: model,
            selectionState: $selectionState,
            onSwipeDelete: { destination = .deleteNote($0) }
        )
        .sheet(isPresented: $destination.addNote) {
            AddNoteView {
                Task { await model.performSearch() }
            }
        }
        #if canImport(UIKit)
        .sheet(isPresented: $destination.addImageOcclusion) {
            AddImageOcclusionNoteView { Task { await model.performSearch() } }
        }
        #endif
        .alert(
            "Some changes didn't apply",
            isPresented: Binding(
                get: { model.errorMessage != nil },
                set: { if !$0 { model.errorMessage = nil } }
            )
        ) {
            Button("OK", role: .cancel) { model.errorMessage = nil }
        } message: {
            Text(model.errorMessage ?? "")
        }
        .sheet(isPresented: $destination.batchTag) {
            BatchTagSheet(noteIDs: selectionState.selectedNoteIDs) {
                Task {
                    selectionState.exitSelectMode()
                    await model.performSearch()
                }
            }
        }
    }

    // MARK: - Toolbar

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        if selectionState.isSelectMode {
            ToolbarItem(placement: .confirmationAction) {
                Button("Done") {
                    selectionState.exitSelectMode()
                }
            }
            selectionToolbar
        } else {
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    Button("Add Note", systemImage: "square.and.pencil") {
                        destination = .addNote
                    }
                    .keyboardShortcut("n", modifiers: .command)
                    Button("Add Image Occlusion", systemImage: "rectangle.on.rectangle") {
                        destination = .addImageOcclusion
                    }
                } label: {
                    Label("Add", systemImage: "plus")
                }
            }
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    if !model.notes.isEmpty {
                        Section {
                            Button("Select", systemImage: "checkmark.circle") {
                                selectionState.enterSelectMode()
                            }
                        }
                        Section {
                            Picker("Sort By", selection: $model.sortOrder) {
                                ForEach(BrowseSortOrder.allCases, id: \.self) { order in
                                    Text(order.rawValue).tag(order)
                                }
                            }
                            .pickerStyle(.inline)
                        }
                    }
                    Section {
                        Button("Find", systemImage: "magnifyingglass") {
                            searchFocused = true
                        }
                        .keyboardShortcut("f", modifiers: .command)
                        Button("Find Duplicates", systemImage: "doc.on.doc") {
                            pendingTool = .duplicates
                        }
                    }
                } label: {
                    Label("More", systemImage: "ellipsis")
                }
            }
        }
    }

    @ToolbarContentBuilder
    private var selectionToolbar: some ToolbarContent {
        ToolbarItem(placement: .bottomBar) {
            Button {
                suspendSelected()
            } label: {
                Label("Suspend", systemImage: "pause.circle")
            }
            .disabled(selectionState.isEmpty)
        }
        ToolbarItem(placement: .bottomBar) { Spacer() }
        ToolbarItem(placement: .bottomBar) {
            Menu {
                Button { applyFlag(1) } label: { Label("Red flag",       systemImage: "flag.fill") }
                Button { applyFlag(2) } label: { Label("Orange flag",    systemImage: "flag.fill") }
                Button { applyFlag(3) } label: { Label("Green flag",     systemImage: "flag.fill") }
                Button { applyFlag(4) } label: { Label("Blue flag",      systemImage: "flag.fill") }
                Button { applyFlag(5) } label: { Label("Pink flag",      systemImage: "flag.fill") }
                Button { applyFlag(6) } label: { Label("Turquoise flag", systemImage: "flag.fill") }
                Button { applyFlag(7) } label: { Label("Purple flag",    systemImage: "flag.fill") }
                Divider()
                Button { applyFlag(0) } label: { Label("Clear flag",     systemImage: "flag.slash") }
            } label: {
                Label("Flag", systemImage: "flag")
            }
            .disabled(selectionState.isEmpty)
        }
        ToolbarItem(placement: .bottomBar) { Spacer() }
        ToolbarItem(placement: .bottomBar) {
            Button {
                destination = .batchTag
            } label: {
                Label("Tags", systemImage: "tag")
            }
            .disabled(selectionState.isEmpty)
        }
        ToolbarItem(placement: .bottomBar) { Spacer() }
        ToolbarItem(placement: .bottomBar) {
            Button(role: .destructive) {
                destination = .deleteSelected
            } label: {
                Label("Delete", systemImage: "trash")
            }
            .disabled(selectionState.isEmpty)
        }
    }

    // MARK: - Selection actions

    /// Capture the current selection, drop out of select mode for snappy
    /// feedback, then run the batch mutation on the model.
    private func suspendSelected() {
        let ids = selectionState.selectedNoteIDs
        selectionState.exitSelectMode()
        Task { await model.suspendSelected(ids) }
    }

    private func applyFlag(_ value: UInt32) {
        let ids = selectionState.selectedNoteIDs
        selectionState.exitSelectMode()
        Task { await model.flagSelected(ids, value: value) }
    }

    private func deleteSelected() {
        let ids = selectionState.selectedNoteIDs
        selectionState.exitSelectMode()
        Task { await model.deleteSelected(ids) }
    }
}

// MARK: - BrowseContent

/// Pure rendering for the Browse screen: the note list (with select-mode,
/// swipe-to-delete, and paging hooks) plus the deck filter bar. Reads
/// state from the model and drives mutations through it, but owns no I/O of
/// its own — so it renders in a `#Preview` from a seeded model.
struct BrowseContent: View {
    @Environment(\.palette) private var palette
    @Environment(\.amgiThemeID) private var themeID
    @Environment(\.colorScheme) private var scheme
    @Bindable var model: BrowseModel
    @Binding var selectionState: BrowseSelectionState
    let onSwipeDelete: (NoteRecord) -> Void

    var body: some View {
        VStack(spacing: 0) {
            if !model.allDecks.isEmpty {
                deckFilterBar
                    .fixedSize(horizontal: false, vertical: true)
                    .background(palette.pageBackground(for: scheme))
            }

            noteList
                .overlay {
                    if model.notes.isEmpty && !model.isLoading {
                        emptyState
                    }
                }
        }
    }

    @ViewBuilder
    private var emptyState: some View {
        if model.searchFailed {
            ContentUnavailableView {
                Label("Search Failed", systemImage: "exclamationmark.triangle")
            } description: {
                Text("The collection couldn't be searched.")
            } actions: {
                Button("Try Again") {
                    Task { await model.performSearch(debounce: .zero) }
                }
            }
        } else if model.searchQuery.isEmpty {
            ContentUnavailableView(
                "Browse Notes",
                systemImage: "magnifyingglass",
                description: Text("Search by content or filter by deck.")
            )
        } else {
            ContentUnavailableView.search(text: model.searchText)
        }
    }

    // MARK: - Note List

    private var noteList: some View {
        List {
            ForEach(model.sortedNotes, id: \.id) { note in
                noteRow(note)
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button(role: .destructive) {
                            onSwipeDelete(note)
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
            }

            if model.isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity)
            } else if model.hasPreviousPage || model.hasMorePages {
                HStack {
                    Button("Previous") { Task { await model.loadPreviousPage() } }
                        .disabled(!model.hasPreviousPage)
                    Spacer()
                    Text("Page \(model.pageNumber)")
                    Spacer()
                    Button("Next") { Task { await model.loadNextPage() } }
                        .disabled(!model.hasMorePages)
                }
                .buttonStyle(.borderless)
            }
        }
        .scrollContentBackground(.hidden)
        .amgiPageBackground()
        #if os(iOS)
        .contentMargins(.horizontal, AmgiSpacing.screenHorizontal, for: .scrollContent)
        #endif
    }

    @ViewBuilder
    private func noteRow(_ note: NoteRecord) -> some View {
        HStack {
            if selectionState.isSelectMode {
                // A `Button`, not `.onTapGesture` — VoiceOver announces a
                // tap gesture on a plain row as static text, so the row
                // reads as unactionable and selection can't be reached at
                // all with the screen reader on.
                Button {
                    selectionState.toggle(note.id)
                } label: {
                    HStack {
                        Image(systemName: selectionState.contains(note.id) ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(selectionState.contains(note.id) ? palette.accent : palette.textSecondary)
                            .accessibilityHidden(true)   // the .isSelected trait already says this
                        NoteRowView(note: note, notetypeName: model.notetypeNames[note.mid])
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.pressScale)
                .accessibilityAddTraits(selectionState.contains(note.id) ? .isSelected : [])
            } else {
                HStack {
                    NavigationLink {
                        NoteEditingDestinationView(note: note) {
                            Task { await model.performSearch() }
                        }
                    } label: {
                        NoteRowView(note: note, notetypeName: model.notetypeNames[note.mid])
                    }
                    NoteContextMenuButton(model: model, noteId: note.id) {
                        Task { await model.performSearch() }
                    }
                }
                .contentShape(Rectangle())
                .simultaneousGesture(
                    LongPressGesture(minimumDuration: 0.5).onEnded { _ in
                        selectionState.enterSelectMode(preselect: note.id)
                    }
                )
                // The long press is the only way into select mode, and it's
                // not a gesture VoiceOver can perform — expose it as a named
                // action in the rotor as well.
                .accessibilityAction(named: "Select") {
                    selectionState.enterSelectMode(preselect: note.id)
                }
            }
        }
    }

    // MARK: - Filter Bar

    private var deckFilterBar: some View {
        VStack(spacing: 0) {
            // Top-level deck chips
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    chipButton(label: "All", isSelected: model.activeDeck == nil) {
                        model.parentDeck = nil
                        model.activeDeck = nil
                    }
                    ForEach(model.topLevelDecks) { deck in
                        chipButton(
                            label: deck.name,
                            isSelected: model.parentDeck?.id == deck.id && model.activeDeck?.id == deck.id
                        ) {
                            model.parentDeck = deck
                            model.activeDeck = deck
                        }
                    }
                }
                .padding(.horizontal, AmgiSpacing.screenHorizontal)
                .padding(.vertical, 8)
            }

            // Subdeck row — stays visible as long as a parent with children is selected
            if !model.childDecks.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        // "All" chip = parent deck (includes subdecks)
                        chipButton(
                            label: "All",
                            isSelected: model.activeDeck?.id == model.parentDeck?.id,
                            small: true
                        ) {
                            model.activeDeck = model.parentDeck
                        }
                        ForEach(model.childDecks) { child in
                            chipButton(
                                label: shortName(child.name),
                                isSelected: model.activeDeck?.id == child.id,
                                small: true
                            ) {
                                model.activeDeck = child
                            }
                        }
                    }
                    .padding(.horizontal, AmgiSpacing.screenHorizontal)
                    .padding(.bottom, 8)
                }
            }
        }
    }
}

private extension BrowseContent {
    func chipButton(
        label: String,
        isSelected: Bool,
        small: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(label)
                .amgiFont(small ? .caption : .body)
                .padding(.horizontal, small ? 10 : 12)
                .padding(.vertical, small ? 4 : 6)
                .background(isSelected
                    ? palette.filledActionBackground(themeID: themeID, scheme: scheme)
                    : palette.surface)
                .foregroundStyle(isSelected ? .white : palette.textPrimary)
                .clipShape(Capsule())
        }
        .buttonStyle(.pressScale)
    }

    func shortName(_ fullName: String) -> String {
        String(fullName.split(separator: "::").last ?? Substring(fullName))
    }
}

// MARK: - NoteContextMenuButton

/// Resolves the first cardId for a note lazily on first appear, then shows
/// CardContextMenu.
///
/// The resolved ID is held in local `@State` while the model keeps the shared
/// cache behind `firstCardID(for:)` — so scrolling a row out and back still
/// doesn't re-issue the backend lookup, but one row resolving no longer
/// invalidates every other row's menu button.
@MainActor
struct NoteContextMenuButton: View {
    let model: BrowseModel
    let noteId: NoteID
    var onSuccess: (() -> Void)?

    @State private var cardId: CardID?

    var body: some View {
        Group {
            if let cardId {
                CardContextMenu(
                    cardId: cardId,
                    noteId: noteId,
                    onSuccess: onSuccess
                )
            } else {
                Image(systemName: "ellipsis.circle")
                    .amgiFont(.bodyEmphasis)
                    .foregroundStyle(.tertiary)
            }
        }
        .task(id: noteId) {
            cardId = await model.firstCardID(for: noteId)
        }
    }
}

// MARK: - NoteRowView

struct NoteRowView: View {
    @Environment(\.palette) private var palette
    let note: NoteRecord
    let notetypeName: String?

    private var noteTitle: String {
        let title = CardText.plainText(note.sfld)
        if !title.isEmpty { return String(title.prefix(300)) }
        if note.sfld.range(of: "<img", options: .caseInsensitive) != nil { return "Image note" }
        if note.sfld.contains("[sound:") { return "Audio note" }
        return notetypeName ?? "Untitled note"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(noteTitle)
                .amgiFont(.body)
                .lineLimit(1)
            if let subtitle = composeNoteSubtitle(notetypeName: notetypeName, tags: compactTagSummary(note.tags)) {
                Text(subtitle)
                    .amgiFont(.caption)
                    .foregroundStyle(palette.textSecondary)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
        .accessibilityValue(note.tags)
    }
}

// MARK: - Preview

#if DEBUG
#Preview {
    // Seed the model directly: BrowseContent has no `.task`, so the sample
    // notes aren't overwritten by a load, and no live backend is touched.
    let model = BrowseModel()
    model.notes = [
        NoteRecord(id: NoteID(1), guid: "g1", mid: NotetypeID(1), mod: 1_700_000_300,
                   tags: "vocab", flds: "", sfld: "안녕하세요 — hello", csum: 0),
        NoteRecord(id: NoteID(2), guid: "g2", mid: NotetypeID(1), mod: 1_700_000_200,
                   tags: "marked grammar", flds: "", sfld: "Bonjour le monde", csum: 0),
        NoteRecord(id: NoteID(3), guid: "g3", mid: NotetypeID(2), mod: 1_700_000_100,
                   flds: "", sfld: "The quick brown fox jumps over the lazy dog", csum: 0),
    ]
    model.hasMorePages = false
    model.notetypeNames = [NotetypeID(1): "Basic", NotetypeID(2): "Cloze"]
    return NavigationStack {
        BrowseContent(
            model: model,
            selectionState: .constant(BrowseSelectionState()),
            onSwipeDelete: { _ in }
        )
        .navigationTitle("Browse")
        .navigationBarTitleDisplayMode(.inline)
    }
}
#endif

private struct BrowseSearchFocusModifier: ViewModifier {
    var isFocused: FocusState<Bool>.Binding

    func body(content: Content) -> some View {
        if #available(iOS 18, *) {
            content.searchFocused(isFocused)
        } else {
            content
        }
    }
}
