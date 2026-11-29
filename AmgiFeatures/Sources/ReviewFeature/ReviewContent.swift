//
//  ReviewContent.swift
//  ReviewFeature
//
//  Created by Vladimir Gusev on 27.03.2026.
//

package import SwiftUI
import AmgiCardWeb
import Theme
import UI
import AppCore
import AppShared
import AnkiClients
import AnkiKit
import Dependencies
import BrowseFeature
import TemplatesFeature
import Sharing
import ReviewCore
package import SwiftUINavigation

package extension EnvironmentValues {
    @Entry var reviewerSettingsContent: (@MainActor () -> AnyView)? = nil
}

// MARK: - Content

/// Pure render surface for a review session: the card/finished views,
/// toolbar, and edit/lookup sheets. Takes the session read-only plus pref
/// values and sheet bindings — no lifecycle, so a `#Preview` renders it
/// with a stub session and no backend.
struct ReviewContent: View {
    let session: ReviewSession
    let showRemainingDays: Bool
    let hideReviewerBars: Bool
    let showAnswerButton: Bool
    let hideTopReviewerBar: Bool
    let hideBottomReviewerBar: Bool
    let openLinksExternally: Bool
    let cardContentAlignment: String
    let tapLookup: Bool
    let showNextReviewTime: Bool
    @Binding var destination: ReviewDestination?
    let onDismiss: () -> Void
    var onExitPan: (CGFloat, Bool) -> Void = { _, _ in }

    @Environment(\.palette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.reviewerSettingsContent) private var reviewerSettingsContent
    /// Supplied by the app root — see `EnvironmentValues.lookupPopup`. Keeping
    /// the popup itself out of this target is what keeps it off the Cxx chain.
    @Environment(\.lookupPopup) private var lookupPopup
    @State private var cardActions = CardContextMenuModel()
    @State private var confirmDeleteNote = false
    @State private var showRenderMode = false
    @State private var showReviewSettings = false
    @State private var settingsProgress: CGFloat = 0
    @State private var showHiddenMenu = false
    @State private var hiddenMenuPresented = false
    @State private var lookupHighlight = LookupHighlight()
    @Shared(.appStorage(ReviewPreferences.Keys.showCorrectnessSymbols))
    private var showFeedbackTicks = true

    private var keyboardActive: Bool {
        destination == nil && !confirmDeleteNote && !showRenderMode && !showReviewSettings
    }

    var body: some View { reviewPresentations }

    private var reviewerSurface: some View {
        VStack(spacing: 0) {
            if !topBarHidden {
                reviewerBar
            }

            if let startError = session.startError {
                ReviewStartFailureView(message: startError) { session.start() }
            } else if session.isFinished {
                ReviewFinishedView(session: session, onDone: onDismiss)
            } else {
                ReviewCardArea(
                    session: session,
                    openLinksExternally: openLinksExternally,
                    cardContentAlignment: topBarHidden && bottomBarHidden
                        ? CardWebViewContentAlignment.top.rawValue
                        : cardContentAlignment,
                    tapLookup: tapLookup,
                    showNextReviewTime: showNextReviewTime,
                    showAnswerButton: showAnswerButton && !bottomBarHidden,
                    showRemainingCounts: showRemainingDays,
                    showRatingBar: !bottomBarHidden,
                    showGradeFeedback: showFeedbackTicks,
                    cardBackground: cardBackground,
                    bottomBackground: bottomBackground,
                    lookupHighlight: lookupHighlight,
                    shortcutsEnabled: keyboardActive,
                    lookupQuery: $destination.lookupText
                )
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(cardBackground.ignoresSafeArea(.container))
        .overlay(alignment: .topTrailing) {
            if topBarHidden && session.currentCardId != nil {
                hiddenMenuOverlay
            }
        }
        .task(id: showHiddenMenu && !hiddenMenuPresented) {
            guard showHiddenMenu, !hiddenMenuPresented else { return }
            do { try await Task.sleep(for: .seconds(3)) } catch { return }
            if !hiddenMenuPresented { showHiddenMenu = false }
        }
        .onChange(of: hiddenMenuPresented) { _, presented in
            if !presented { showHiddenMenu = false }
        }
        .onChange(of: session.currentCardId) { resetHiddenMenu() }
        .onChange(of: session.showAnswer) { resetHiddenMenu() }
        .onChange(of: topBarHidden) { resetHiddenMenu() }
        .reviewHaptics(session: session)
    }

    private var reviewerPages: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            ZStack(alignment: .leading) {
                reviewerSurface
                    .offset(x: -settingsProgress * width)
                    .allowsHitTesting(settingsProgress == 0 && !showReviewSettings)
                    .accessibilityHidden(showReviewSettings)
                if let reviewerSettingsContent {
                    NavigationStack {
                        reviewerSettingsContent()
                            #if canImport(UIKit)
                            .toolbar(.visible, for: .navigationBar)
                            #endif
                            .toolbar {
                                ToolbarItem(placement: .topBarLeading) {
                                    Button("Back", systemImage: "chevron.backward") {
                                        settleSettingsPage(at: 0)
                                    }
                                    .labelStyle(.iconOnly)
                                }
                            }
                    }
                    .background(palette.background)
                    .offset(x: (1 - settingsProgress) * width)
                    .allowsHitTesting(showReviewSettings)
                    .accessibilityHidden(!showReviewSettings)
                }
            }
            .clipped()
            .background {
                VStack(spacing: 0) {
                    (showReviewSettings ? palette.background : topBarHidden ? cardBackground : .black)
                        .frame(height: geometry.safeAreaInsets.top)
                    Spacer(minLength: 0)
                    (showReviewSettings ? palette.background : bottomBackground)
                        .frame(height: geometry.safeAreaInsets.bottom)
                }
                .ignoresSafeArea(.container, edges: [.top, .bottom])
                .accessibilityHidden(true)
            }
        }
    }

    private func settleSettingsPage(at progress: CGFloat) {
        withAnimation(reduceMotion ? .easeOut(duration: 0.14) : .spring(duration: 0.32, bounce: 0.02)) {
            settingsProgress = progress
            showReviewSettings = progress == 1
        }
    }

    private func applySettingsPan(_ progress: CGFloat, settled: Bool) {
        if settled { settleSettingsPage(at: progress) }
        else { settingsProgress = progress }
    }

    private var routedReviewer: some View {
        reviewerPages
        .accessibilityAction(named: Text("Review settings")) {
            if keyboardActive && !session.isAdvancing && reviewerSettingsContent != nil {
                settleSettingsPage(at: 1)
            }
        }
        .accessibilityAction(.escape) {
            if showReviewSettings { settleSettingsPage(at: 0) }
            else if keyboardActive && !session.isAdvancing { onDismiss() }
        }
        #if canImport(UIKit)
        .gesture(ReviewEdgePan(edge: .right, isEnabled: keyboardActive && !session.isAdvancing && reviewerSettingsContent != nil) {
            progress, settled in applySettingsPan(progress, settled: settled)
        })
        .gesture(ReviewEdgePan(edge: .left, isEnabled: showReviewSettings || (keyboardActive && !session.isAdvancing)) {
            progress, settled in
            if showReviewSettings {
                applySettingsPan(1 - progress, settled: settled)
            } else {
                onExitPan(progress, settled)
            }
        })
        #endif
    }

    private var reviewPresentations: some View {
        routedReviewer
        .cardActionPresentations(
            model: cardActions,
            cardId: session.currentCardId,
            noteId: session.currentNote?.id,
            confirmDeleteNote: $confirmDeleteNote,
            onAction: { _ in Task { await session.refreshUndoStatus() } }
        )
        .sheet(isPresented: $showRenderMode) {
            RenderModeSheet(
                explainer: renderModeExplainer,
                template: session.currentTemplateTarget,
                templateName: session.templateName,
                onChanged: { session.reresolveCurrentCard() }
            )
        }
        .sheet(item: $destination.editNote) { note in
            NavigationStack {
                NoteEditorView(note: note) {
                    Task { await session.refreshAfterEdit() }
                }
            }
        }
        .sheet(item: $destination.editTemplate) { target in
            NavigationStack {
                TemplateEditorView(
                    notetypeId: target.notetypeId,
                    initialTemplateIndex: target.ordinal,
                    mode: .currentCard,
                    onSaved: { await session.refreshAfterEdit() }
                )
            }
        }
        .sheet(isPresented: Binding($destination.rwkvCardInfo)) {
            if case .rwkvCardInfo(let cardId) = destination {
                RwkvCardInfoView(cardId: cardId)
            }
        }
        .sheet(isPresented: Binding($destination.lookup), onDismiss: { lookupHighlight.clear() }) {
            if let lookupPopup {
                lookupPopup.popup(
                    query: destination.lookupText ?? "",
                    onMatched: { lookupHighlight.show(matched: $0) },
                    onDismiss: { destination = nil }
                )
            }
        }
    }

    private var topBarHidden: Bool { hideReviewerBars || hideTopReviewerBar }
    private var bottomBarHidden: Bool { hideReviewerBars || hideBottomReviewerBar }

    private var bottomBackground: Color {
        bottomBarHidden ? cardBackground : .black
    }

    private var cardBackground: Color {
        switch session.resolvedMode {
        case .native:
            return palette.surface
        case .html:
            return session.cardChromeColor == .clear ? palette.background : session.cardChromeColor
        }
    }

    private var reviewerBar: some View {
        ZStack {
            HStack(spacing: 16) {
                ReviewUndoButton(session: session, shortcutEnabled: keyboardActive)
                ReviewRedoButton(session: session, shortcutEnabled: keyboardActive)
            }

            HStack {
                Button(action: onDismiss) {
                    Image(systemName: "chevron.backward")
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("Back")
                .disabled(session.isAdvancing)
                Spacer()
                reviewerMenu
            }
        }
        .padding(.horizontal, 12)
        .buttonStyle(.plain)
        .background(Color.black, ignoresSafeAreaEdges: .top)
        .foregroundStyle(Color.white)
    }

    private var reviewerMenu: some View { cardActionsMenu() }

    private func cardActionsMenu(popover: Binding<Bool>? = nil) -> some View {
        CardActionsMenu(
            session: session,
            cardActions: cardActions,
            destination: $destination,
            confirmDeleteNote: $confirmDeleteNote,
            onShowRenderMode: { showRenderMode = true },
            popoverPresented: popover
        )
    }

    private var hiddenMenuOverlay: some View {
        GeometryReader { geometry in
            ZStack(alignment: .topTrailing) {
                if keyboardActive {
                    Button {
                        showHiddenMenu.toggle()
                    } label: {
                        Color.clear
                            .frame(width: geometry.size.width / 3, height: min(120, geometry.size.height))
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(showHiddenMenu ? "Hide reviewer menu" : "Show reviewer menu")
                }

                // The reveal region still intercepts card taps while the dots are visible.
                // The dots themselves open the menu above that region.
                if showHiddenMenu {
                    cardActionsMenu(popover: $hiddenMenuPresented)
                        .background(palette.surfaceElevated, in: Circle())
                        .padding(8)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
        }
    }

    private func resetHiddenMenu() {
        hiddenMenuPresented = false
        showHiddenMenu = false
    }

    private var renderModeExplainer: String {
        switch session.resolvedMode {
        case .native:
            return "shown with the built-in renderer."
        case .html:
            let prefs = currentRenderEnginePreferences(
                mid: session.currentNote?.mid,
                ord: Int(session.currentCardOrdinal)
            )
            if (prefs.override ?? prefs.global) == .alwaysHTML {
                return "shown with its own template, because you chose that below."
            }
            return "shown with its own template, because it uses formatting the built-in renderer can't show."
        }
    }
}

struct ReviewGradeFeedback: View {
    let session: ReviewSession

    @Environment(\.palette) private var palette
    @State private var rating: Rating?

    var body: some View {
        ZStack {
            if let rating {
                Label(rating.reviewLabel, systemImage: rating == .again ? "xmark" : "checkmark")
                    .amgiFont(.bodyEmphasis)
                    .foregroundStyle(rating.reviewColor(in: palette))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(palette.surfaceElevated, in: RoundedRectangle(cornerRadius: 8))
                    .overlay {
                        RoundedRectangle(cornerRadius: 8)
                            .strokeBorder(rating.reviewColor(in: palette).opacity(0.65), lineWidth: 1)
                    }
                .transition(.opacity)
            }
        }
        .padding(.bottom, 12)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .task(id: session.answerTapCount) {
            guard session.answerTapCount > 0, !Task.isCancelled else { return }
            var transaction = Transaction(animation: nil)
            transaction.disablesAnimations = true
            withTransaction(transaction) {
                rating = session.tappedRating
            }
            do {
                try await Task.sleep(for: .milliseconds(500))
            } catch {
                return
            }
            guard !Task.isCancelled else { return }
            withAnimation(AmgiMotion.quick) {
                rating = nil
            }
        }
        .onChange(of: session.answerError) { _, error in
            if error != nil { rating = nil }
        }
        .onChange(of: session.undoneCount) { _, _ in
            rating = nil
        }
    }
}

private struct ReviewHaptics: ViewModifier {
    let session: ReviewSession

    func body(content: Content) -> some View {
        content
            .sensoryFeedback(trigger: session.answerTapCount) { _, _ in
                session.tappedRating == .again
                    ? .impact(weight: .medium)
                    : .impact(weight: .light)
            }
            .sensoryFeedback(.impact(flexibility: .soft), trigger: session.undoneCount)
            .sensoryFeedback(.impact(flexibility: .soft), trigger: session.redoneCount)
            .sensoryFeedback(trigger: session.isFinished) { _, finished in
                finished ? .success : nil
            }
    }
}

private extension View {
    func reviewHaptics(session: ReviewSession) -> some View {
        modifier(ReviewHaptics(session: session))
    }
}

// MARK: - Toolbar items

/// The desktop's Edit > Undo (Ctrl+Z), named after the step it reverts.
private struct ReviewUndoButton: View {
    let session: ReviewSession
    let shortcutEnabled: Bool

    var body: some View {
        Button {
            session.undo()
        } label: {
            Image(systemName: "arrow.uturn.backward")
                .frame(width: 44, height: 44)
        }
        .disabled(!session.canUndo || session.isAdvancing)
        .keyboardShortcut(shortcutEnabled ? KeyboardShortcut("z", modifiers: .command) : nil)
        .accessibilityLabel(session.undoStatus.undoTitle)
    }
}

/// The desktop's Edit > Redo (Ctrl+Shift+Z).
private struct ReviewRedoButton: View {
    let session: ReviewSession
    let shortcutEnabled: Bool

    var body: some View {
        Button {
            session.redo()
        } label: {
            Image(systemName: "arrow.uturn.forward")
                .frame(width: 44, height: 44)
        }
        .disabled(!session.canRedo || session.isAdvancing)
        .keyboardShortcut(shortcutEnabled ? KeyboardShortcut("z", modifiers: [.command, .shift]) : nil)
        .accessibilityLabel(session.undoStatus.redoTitle)
    }
}

// MARK: - Card actions

private struct CardActionsMenu: View {
    let session: ReviewSession
    let cardActions: CardContextMenuModel
    @Binding var destination: ReviewDestination?
    @Binding var confirmDeleteNote: Bool
    let onShowRenderMode: () -> Void
    var popoverPresented: Binding<Bool>? = nil
    @State private var deferredAction: (() -> Void)?
    @State private var popoverDeleteConfirmation = false

    @Shared(.appStorage(ReviewPreferences.Keys.hideReviewerBars))
    private var hideAllBars = false
    @Shared(.appStorage(ReviewPreferences.Keys.hideTopReviewerBar))
    private var hideTopBar = false
    @Shared(.appStorage(ReviewPreferences.Keys.hideBottomReviewerBar))
    private var hideBottomBar = false
    @Shared(.appStorage(ReviewPreferences.Keys.showRemainingDays))
    private var showCounts = true

    @Environment(\.palette) private var palette
    @Dependency(\.rwkvClient) private var rwkv

    var body: some View {
        if let popoverPresented {
            Button {
                popoverPresented.wrappedValue = true
            } label: {
                menuLabel
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Card actions")
            .popover(isPresented: popoverPresented, arrowEdge: .top) {
                List { items }
                    .listStyle(.plain)
                    .frame(idealWidth: 285, idealHeight: 440)
                    .presentationCompactAdaptation(.popover)
                    .onChange(of: popoverDeleteConfirmation) { _, confirm in
                        if confirm { presentAfterMenuCloses { confirmDeleteNote = true } }
                    }
                    .onDisappear {
                        let action = deferredAction
                        deferredAction = nil
                        action?()
                    }
            }
        } else {
            Menu { items } label: { menuLabel }
                .accessibilityLabel("Card actions")
        }
    }

    @ViewBuilder
    private var items: some View {
            if let cardId = session.currentCardId {
                CardActionSections(
                    model: cardActions,
                    cardId: cardId,
                    noteId: session.currentNote?.id,
                    confirmDeleteNote: $confirmDeleteNote,
                    arrangement: .reviewerPrimary,
                    onAction: refreshUndo
                )
            }

            Section {
                Toggle(isOn: Binding($hideBottomBar)) {
                    Label("Hide bottom bar", systemImage: "rectangle.bottomthird.inset")
                }
                .disabled(hideAllBars)
                Toggle(isOn: Binding($hideTopBar)) {
                    Label("Hide top bar", systemImage: "rectangle.topthird.inset")
                }
                .disabled(hideAllBars)
                Toggle(isOn: Binding($hideAllBars)) {
                    Label("Hide all reviewer bars", systemImage: "rectangle.expand.vertical")
                }
                Toggle(isOn: Binding(get: { !showCounts }, set: { showCounts = !$0 })) {
                    Label("Hide counts", systemImage: "number")
                }
            }

            if let cardId = session.currentCardId {
                CardFlagPicker(model: cardActions, cardId: cardId, useSubmenu: true, onAction: refreshUndo)
            }

            Section {
                Button {
                    let note = session.currentNote
                    presentAfterMenuCloses { destination = note.map(ReviewDestination.editNote) }
                } label: {
                    Label("Edit Note", systemImage: "pencil")
                }
                .disabled(session.currentNote == nil)

                Button {
                    let target = session.currentTemplateTarget
                    presentAfterMenuCloses { destination = target.map(ReviewDestination.editTemplate) }
                } label: {
                    Label("Edit Template", systemImage: "square.and.pencil")
                }
                .disabled(session.currentTemplateTarget == nil)

                Button {
                    presentAfterMenuCloses(onShowRenderMode)
                } label: {
                    Label("Card Rendering", systemImage: "chevron.left.forwardslash.chevron.right")
                }

                Button {
                    if session.isAudioPlaying {
                        session.bumpStopAudioRequest()
                    } else {
                        session.bumpReplayRequest()
                    }
                } label: {
                    Label(
                        session.isAudioPlaying ? "Stop Audio" : "Replay Audio",
                        systemImage: session.isAudioPlaying ? "pause.circle" : "play.circle"
                    )
                }
                .disabled(session.currentNote == nil)

                if rwkv.isAvailable(), let cardId = session.currentCardId {
                    Button {
                        presentAfterMenuCloses { destination = .rwkvCardInfo(cardId) }
                    } label: {
                        Label("RWKV Card Info", systemImage: "brain")
                    }
                }
            }

            if let cardId = session.currentCardId {
                CardActionSections(
                    model: cardActions,
                    cardId: cardId,
                    noteId: session.currentNote?.id,
                    confirmDeleteNote: popoverPresented == nil ? $confirmDeleteNote : $popoverDeleteConfirmation,
                    arrangement: .reviewerSecondary,
                    onAction: refreshUndo
                )
            }
    }

    private var menuLabel: some View {
        Image(systemName: "ellipsis.circle")
            .frame(width: 44, height: 44)
            .foregroundStyle(palette.accent)
    }

    private func presentAfterMenuCloses(_ action: @escaping () -> Void) {
        if let popoverPresented {
            deferredAction = action
            popoverPresented.wrappedValue = false
        } else {
            action()
        }
    }

    /// A card action is now the step Undo reverts.
    private func refreshUndo(_ shouldAdvance: Bool) {
        if shouldAdvance {
            popoverPresented?.wrappedValue = false
            session.start()
        } else {
            Task { await session.refreshUndoStatus() }
        }
    }
}

private struct ReviewStartFailureView: View {
    let message: String
    let onRetry: () -> Void

    var body: some View {
        ContentUnavailableView {
            Label("Couldn't Start Reviewing", systemImage: "exclamationmark.triangle")
        } description: {
            Text(message)
        } actions: {
            Button("Try Again", action: onRetry)
                .buttonStyle(AmgiPrimaryButtonStyle())
        }
    }
}

private struct ReviewFinishedView: View {
    let session: ReviewSession
    let onDone: () -> Void

    @Environment(\.palette) private var palette
    @ScaledMetric(relativeTo: .largeTitle) private var glyphSize: CGFloat = 64

    var body: some View {
        VStack(spacing: AmgiSpacing.lg) {
            Spacer()
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: glyphSize))
                .foregroundStyle(palette.positive)
                .accessibilityHidden(true)   // "Congratulations!" below says it
            Text("Congratulations!")
                .amgiFont(.sectionHeading)
                .foregroundStyle(palette.textPrimary)
            Text("You've reviewed \(session.sessionStats.reviewed) cards")
                .amgiFont(.body)
                .foregroundStyle(palette.textSecondary)
            if session.sessionStats.reviewed > 0 {
                Text("Accuracy: \(Int(session.sessionStats.accuracy * 100))%")
                    .amgiFont(.body)
                    .foregroundStyle(palette.textSecondary)
            }
            Spacer()
            Button("Done", action: onDone)
                .buttonStyle(AmgiPrimaryButtonStyle())
                .padding()
        }
    }
}

// MARK: - Previews

#if DEBUG
#Preview("Question") {
    ReviewContent(
        session: .preview(showAnswer: false),
        showRemainingDays: true,
        hideReviewerBars: false,
        showAnswerButton: true,
        hideTopReviewerBar: false,
        hideBottomReviewerBar: false,
        openLinksExternally: true,
        cardContentAlignment: CardWebViewContentAlignment.center.rawValue,
        tapLookup: true,
        showNextReviewTime: true,
        destination: .constant(nil),
        onDismiss: {}
    )
}

#Preview("Answer") {
    ReviewContent(
        session: .preview(showAnswer: true),
        showRemainingDays: true,
        hideReviewerBars: false,
        showAnswerButton: true,
        hideTopReviewerBar: false,
        hideBottomReviewerBar: false,
        openLinksExternally: true,
        cardContentAlignment: CardWebViewContentAlignment.center.rawValue,
        tapLookup: true,
        showNextReviewTime: true,
        destination: .constant(nil),
        onDismiss: {}
    )
}

#Preview("Finished") {
    ReviewContent(
        session: .preview(isFinished: true),
        showRemainingDays: true,
        hideReviewerBars: false,
        showAnswerButton: true,
        hideTopReviewerBar: false,
        hideBottomReviewerBar: false,
        openLinksExternally: true,
        cardContentAlignment: CardWebViewContentAlignment.center.rawValue,
        tapLookup: true,
        showNextReviewTime: true,
        destination: .constant(nil),
        onDismiss: {}
    )
}
#endif
