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
    var onExit: () -> Void = {}

    @Environment(\.palette) private var palette
    @Environment(\.reviewerSettingsContent) private var reviewerSettingsContent
    /// Supplied by the app root — see `EnvironmentValues.lookupPopup`. Keeping
    /// the popup itself out of this target is what keeps it off the Cxx chain.
    @Environment(\.lookupPopup) private var lookupPopup
    @State private var cardActions = CardContextMenuModel()
    @State private var confirmDeleteNote = false
    @State private var showRenderMode = false
    @State private var showReviewSettings = false
    @State private var showHiddenMenu = false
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
            if showFeedbackTicks {
                ReviewGradeFeedback(session: session)
            }
        }
        .overlay(alignment: .topTrailing) {
            if topBarHidden && keyboardActive && session.currentCardId != nil {
                if showHiddenMenu {
                    reviewerMenu
                        .background(palette.surfaceElevated, in: Circle())
                        .padding(8)
                } else {
                    Button {
                        showHiddenMenu = true
                    } label: {
                        Color.clear
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Show reviewer menu")
                    .padding(8)
                }
            }
        }
        .onChange(of: session.currentCardId) { showHiddenMenu = false }
        .onChange(of: session.showAnswer) { showHiddenMenu = false }
        .onChange(of: topBarHidden) { showHiddenMenu = false }
        .reviewHaptics(session: session)
    }

    private var routedReviewer: some View {
        reviewerSurface
        .accessibilityAction(named: Text("Review settings")) {
            if keyboardActive && !session.isAdvancing && reviewerSettingsContent != nil {
                showReviewSettings = true
            }
        }
        .accessibilityAction(.escape) {
            if keyboardActive && !session.isAdvancing { onDismiss() }
        }
        #if canImport(UIKit)
        .toolbar(.hidden, for: .navigationBar, .tabBar)
        .background {
            ReviewBackSwipe(
                isEnabled: keyboardActive && !session.isAdvancing,
                onExit: onExit,
                onOpenSettings: reviewerSettingsContent == nil ? nil : { showReviewSettings = true }
            )
                .frame(width: 0, height: 0)
                .accessibilityHidden(true)
        }
        #endif
        .navigationDestination(isPresented: $showReviewSettings) {
            if let reviewerSettingsContent {
                reviewerSettingsContent()
                    .navigationBarBackButtonHidden(false)
                    #if canImport(UIKit)
                    .toolbar(.visible, for: .navigationBar)
                    .toolbar(.hidden, for: .tabBar)
                    #endif
            }
        }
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

    private var reviewerMenu: some View {
        CardActionsMenu(
            session: session,
            cardActions: cardActions,
            destination: $destination,
            confirmDeleteNote: $confirmDeleteNote,
            onShowRenderMode: { showRenderMode = true }
        )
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

private struct ReviewGradeFeedback: View {
    let session: ReviewSession

    @Environment(\.palette) private var palette
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor
    @State private var rating: Rating?

    var body: some View {
        ZStack {
            if let rating {
                HStack(spacing: AmgiSpacing.xs) {
                    Image(systemName: rating == .again ? "xmark" : "checkmark")
                        .amgiFont(.bodyEmphasis)
                        .foregroundStyle(rating.reviewColor(in: palette))

                    if differentiateWithoutColor {
                        Text(rating.reviewLabel)
                            .amgiFont(.caption)
                            .foregroundStyle(palette.textPrimary)
                    }
                }
                .padding(AmgiSpacing.sm)
                .background(palette.surfaceElevated, in: Capsule())
                .overlay {
                    Capsule().strokeBorder(palette.separator, lineWidth: 1)
                }
                .transition(.opacity)
            }
        }
        .padding(.top, AmgiSpacing.sm)
        .padding(.trailing, AmgiSpacing.md)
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

    @Environment(\.palette) private var palette
    @Dependency(\.rwkvClient) private var rwkv

    var body: some View {
        Menu {
            if let cardId = session.currentCardId {
                CardFlagPicker(model: cardActions, cardId: cardId, onAction: refreshUndo)
            }

            Section {
                Button {
                    destination = session.currentNote.map(ReviewDestination.editNote)
                } label: {
                    Label("Edit Note", systemImage: "pencil")
                }
                .disabled(session.currentNote == nil)

                Button {
                    destination = session.currentTemplateTarget.map(ReviewDestination.editTemplate)
                } label: {
                    Label("Edit Template", systemImage: "square.and.pencil")
                }
                .disabled(session.currentTemplateTarget == nil)

                Button {
                    // Empty initial query opens the popup focused for typing.
                    // Future enhancement: forward CardWebView text-selection so
                    // the query is pre-populated.
                    destination = .lookup("")
                } label: {
                    Label("Look Up", systemImage: "character.book.closed")
                }

                Button(action: onShowRenderMode) {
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
                        destination = .rwkvCardInfo(cardId)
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
                    confirmDeleteNote: $confirmDeleteNote,
                    onAction: refreshUndo
                )
            }
        } label: {
            Image(systemName: "ellipsis.circle")
                .frame(width: 44, height: 44)
                .foregroundStyle(
                    cardActions.currentFlag == 0
                        ? palette.accent
                        : CardFlag.color(cardActions.currentFlag)
                )
        }
        .accessibilityLabel("Card actions")
    }

    /// A card action is now the step Undo reverts.
    private func refreshUndo(_: Bool) {
        Task { await session.refreshUndoStatus() }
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
