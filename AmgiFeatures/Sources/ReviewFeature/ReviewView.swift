//
//  ReviewView.swift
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
package import AnkiKit
import Dependencies
import BrowseFeature
import TemplatesFeature
import Sharing
import ReviewCore
import SwiftUINavigation


/// Container: owns the `ReviewSession`, the review preferences, the sheet
/// selection state, and the session lifecycle (`start()`, audio-session
/// application, widget snapshot on disappear). Hands the session plus pref
/// values and sheet bindings to the pure `ReviewContent`, which is what the
/// `#Preview`s build with a stub session.
package struct ReviewView: View {
    let deckId: DeckID
    let isOpening: Bool
    let onFirstContentReady: (Color) -> Void
    let onExitPan: (CGFloat, Bool) -> Void
    let onDismiss: () -> Void

    @Shared(.appStorage(ReviewPreferences.Keys.openLinksExternally))
    private var openLinksExternally: Bool = true

    @Shared(.appStorage(ReviewPreferences.Keys.hideReviewerBars))
    private var hideReviewerBars: Bool = false


    @Shared(.appStorage(ReviewPreferences.Keys.hideTopReviewerBar))
    private var hideTopReviewerBar: Bool = false

    @Shared(.appStorage(ReviewPreferences.Keys.hideBottomReviewerBar))
    private var hideBottomReviewerBar: Bool = false

    @Shared(.appStorage(ReviewPreferences.Keys.showRemainingDays))
    private var showRemainingDays: Bool = true

    @Shared(.appStorage(ReviewPreferences.Keys.showNextReviewTime))
    private var showNextReviewTime: Bool = true

    @Shared(.appStorage(ReviewPreferences.Keys.playAudioInSilentMode))
    private var playAudioInSilentMode: Bool = false

    @State private var session: ReviewSession
    @State private var destination: ReviewDestination?
    @State private var started = false
    @State private var ended = false
    @Environment(\.palette) private var palette

    package init(
        deckId: DeckID,
        isOpening: Bool,
        onFirstContentReady: @escaping (Color) -> Void,
        onExitPan: @escaping (CGFloat, Bool) -> Void,
        onDismiss: @escaping () -> Void
    ) {
        self.deckId = deckId
        self.isOpening = isOpening
        self.onFirstContentReady = onFirstContentReady
        self.onExitPan = onExitPan
        self.onDismiss = onDismiss
        self._session = State(initialValue: ReviewSession(deckId: deckId))
    }

    package var body: some View {
        ReviewContent(
            session: session,
            showRemainingDays: showRemainingDays,
            hideReviewerBars: hideReviewerBars,
            hideTopReviewerBar: hideTopReviewerBar,
            hideBottomReviewerBar: hideBottomReviewerBar,
            openLinksExternally: openLinksExternally,
            showNextReviewTime: showNextReviewTime,
            destination: $destination,
            isOpening: isOpening,
            onCardReady: reportContentReady,
            onDismiss: onDismiss,
            onExitPan: onExitPan
        )
        .task {
            guard !started else { return }
            started = true
            ReviewAudioSession.apply(playInSilent: playAudioInSilentMode)
            session.start()
        }
        .onChange(of: contentReady, initial: true) { _, ready in
            if ready { reportContentReady() }
        }
        .alert(
            "Couldn't save that review",
            isPresented: Binding(
                get: { session.answerError != nil },
                set: { if !$0 { session.answerError = nil } }
            )
        ) {
            Button("OK", role: .cancel) { session.answerError = nil }
        } message: {
            Text(session.answerError ?? "")
        }
        .onChange(of: playAudioInSilentMode) { _, newValue in
            ReviewAudioSession.apply(playInSilent: newValue)
        }
        .onDisappear(perform: finishSession)
    }

    private var contentReady: Bool {
        if session.startError != nil || session.isFinished { return true }
        if case .native = session.resolvedMode { return session.currentCardId != nil }
        return false
    }

    private func reportContentReady() {
        guard isOpening else { return }
        onFirstContentReady(ReviewContent.cardBackground(for: session, palette: palette))
    }

    private func finishSession() {
        guard started, !ended else { return }
        ended = true
        ReviewAudioSession.release()
        Task { await writeWidgetSnapshot() }
    }
}
