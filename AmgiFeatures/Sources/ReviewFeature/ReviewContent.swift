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
/// toolbar, and editing sheets. Takes the session read-only plus pref
/// values and sheet bindings — no lifecycle, so a `#Preview` renders it
/// with a stub session and no backend.
struct ReviewContent: View {
    let session: ReviewSession
    let showRemainingDays: Bool
    let hideReviewerBars: Bool
    let hideTopReviewerBar: Bool
    let hideBottomReviewerBar: Bool
    let openLinksExternally: Bool
    let showNextReviewTime: Bool
    @Binding var destination: ReviewDestination?
    var isOpening = false
    var onCardReady: () -> Void = {}
    let onDismiss: () -> Void
    var onExitPan: (CGFloat, Bool) -> Void = { _, _ in }

    @Environment(\.palette) private var palette
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.reviewerSettingsContent) private var reviewerSettingsContent
    @State private var cardActions = CardContextMenuModel()
    @State private var confirmDeleteNote = false
    @State private var showRenderMode = false
    @State private var showReviewSettings = false
    @State private var settingsProgress: CGFloat = 0
    @State private var mountsReviewSettings = false
    @State private var showHiddenMenu = false
    @State private var showLandscapeNavigation = false
    @State private var hiddenMenuPresented = false
    @Shared(.appStorage(ReviewPreferences.Keys.matchBothReviewerBars))
    private var matchBothReviewerBars = false

    @Shared(.appStorage(ReviewPreferences.Keys.matchTopReviewerBar))
    private var matchTopReviewerBar = false

    @Shared(.appStorage(ReviewPreferences.Keys.matchBottomReviewerBar))
    private var matchBottomReviewerBar = false

    @Shared(.appStorage(ReviewPreferences.Keys.hideReviewerTopControls))
    private var hideReviewerTopControls = false

    @Shared(.appStorage(ReviewPreferences.Keys.hideReviewStatusBar))
    private var hideReviewStatusBar = false

    @Shared(.appStorage(ReviewPreferences.Keys.showRevealButton))
    private var showRevealButton = false

    @Shared(.appStorage(ReviewPreferences.Keys.showCorrectnessSymbols))
    private var showFeedbackTicks = true

    private var keyboardActive: Bool {
        destination == nil && !confirmDeleteNote && !showRenderMode && !showReviewSettings && !hiddenMenuPresented
    }

    var body: some View { reviewPresentations }

    private func reviewerSurface(landscape: Bool, insets: EdgeInsets) -> some View {
        VStack(spacing: 0) {
            if !topBarHidden {
                reviewerBar(landscape: landscape)
                    .frame(height: visibleTopBarHeight)
            }

            if let startError = session.startError {
                ReviewStartFailureView(message: startError) { session.start() }
            } else if session.isFinished {
                ReviewFinishedView(session: session, onDone: onDismiss)
            } else {
                ReviewCardArea(
                    session: session,
                    openLinksExternally: openLinksExternally,
                    showNextReviewTime: showNextReviewTime,
                    showRemainingCounts: showRemainingDays,
                    showRevealButton: showRevealButton && !bottomBarHidden,
                    showRatingBar: !bottomBarHidden,
                    compactTopInset: topBarHidden,
                    landscapeInsets: landscape ? insets : nil,
                    cardBackground: cardBackground,
                    bottomBackground: bottomBackground,
                    shortcutsEnabled: keyboardActive,
                    onCardReady: onCardReady
                )
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay(alignment: .topLeading) {
            if landscape {
                landscapeNavigationOverlay
            }
        }
        .overlay(alignment: .topTrailing) {
            if session.currentCardId != nil {
                cardActionsOverlay(landscape: landscape)
            }
        }
        .overlay(alignment: .topTrailing) {
            if showFeedbackTicks {
                ReviewGradeFeedback(session: session, landscape: landscape)
                    .frame(width: landscape ? 44 : nil, height: landscape ? 44 : nil)
                    .padding(.top, landscape ? 4 : 10 + (topBarHidden ? 0 : visibleTopBarHeight))
                    .padding(.trailing, landscape ? 56 : 12)
            }
        }
        .task(id: showHiddenMenu && !hiddenMenuPresented) {
            guard showHiddenMenu, !hiddenMenuPresented else { return }
            do { try await Task.sleep(for: .seconds(3)) } catch { return }
            if !hiddenMenuPresented {
                withAnimation(AmgiMotion.quick) { showHiddenMenu = false }
            }
        }
        .task(id: showLandscapeNavigation) {
            guard showLandscapeNavigation else { return }
            do { try await Task.sleep(for: .seconds(3)) } catch { return }
            withAnimation(AmgiMotion.quick) { showLandscapeNavigation = false }
        }
        .onChange(of: hiddenMenuPresented) { _, presented in
            if !presented {
                withAnimation(AmgiMotion.quick) { showHiddenMenu = false }
            }
        }
        .onChange(of: session.currentCardId) { resetHiddenMenu() }
        .onChange(of: session.showAnswer) { resetHiddenMenu() }
        .onChange(of: topBarHidden) { resetHiddenMenu() }
        .onChange(of: hideReviewerTopControls) { resetHiddenMenu() }
        .onChange(of: showReviewSettings) { resetHiddenMenu() }
        .onChange(of: landscape) { resetHiddenMenu() }
        .reviewHaptics(session: session)
    }

    private func reviewerPages(_ geometry: GeometryProxy, landscape: Bool) -> some View {
        let width = geometry.size.width + (landscape ? geometry.safeAreaInsets.leading + geometry.safeAreaInsets.trailing : 0)
        return ZStack(alignment: .leading) {
            reviewerSurface(landscape: landscape, insets: geometry.safeAreaInsets)
                .background {
                    // Keep the safe-area fills attached to the moving page.
                    VStack(spacing: 0) {
                        topBackground.frame(height: geometry.safeAreaInsets.top)
                        cardBackground
                        bottomBackground.frame(height: geometry.safeAreaInsets.bottom)
                    }
                    .ignoresSafeArea(.container, edges: landscape ? .all : .vertical)
                }
                .offset(x: -settingsProgress * width)
                .allowsHitTesting(settingsProgress == 0 && !showReviewSettings)
                .accessibilityHidden(showReviewSettings)
            if mountsReviewSettings, let reviewerSettingsContent {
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
                .background(palette.pageBackground(for: colorScheme).ignoresSafeArea(.container, edges: landscape ? .all : .vertical))
                .offset(x: (1 - settingsProgress) * width)
                .allowsHitTesting(showReviewSettings)
                .accessibilityHidden(!showReviewSettings)
            }
        }
    }

    private func settleSettingsPage(at progress: CGFloat) {
        if progress > 0 { mountsReviewSettings = true }
        withAnimation(reduceMotion ? .easeOut(duration: 0.14) : .spring(duration: 0.32, bounce: 0.02)) {
            settingsProgress = progress
            showReviewSettings = progress == 1
        } completion: {
            if settingsProgress == 0 && !showReviewSettings {
                mountsReviewSettings = false
            }
        }
    }

    private func applySettingsPan(_ progress: CGFloat, settled: Bool) {
        if settled {
            settleSettingsPage(at: progress)
        } else {
            if progress > 0 { mountsReviewSettings = true }
            settingsProgress = progress
        }
    }

    private var routedReviewer: some View {
        GeometryReader { geometry in
            let landscape = geometry.size.width > geometry.size.height &&
                (verticalSizeClass == .compact || horizontalSizeClass == .regular)
            reviewerPages(geometry, landscape: landscape)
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
                .gesture(ReviewEdgePan(edge: .right, isEnabled: !landscape && keyboardActive && !session.isAdvancing && reviewerSettingsContent != nil) {
                    progress, settled in applySettingsPan(progress, settled: settled)
                })
                .gesture(ReviewEdgePan(edge: .left, isEnabled: !landscape && (showReviewSettings || (keyboardActive && !session.isAdvancing))) {
                    progress, settled in
                    if showReviewSettings {
                        applySettingsPan(1 - progress, settled: settled)
                    } else {
                        onExitPan(progress, settled)
                    }
                })
                #endif
        }
    }

    private var reviewPresentations: some View {
        routedReviewer
        #if canImport(UIKit)
        .statusBarHidden(hideReviewStatusBar && !isOpening && !showReviewSettings)
        #endif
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
    }

    private let visibleTopBarHeight: CGFloat = 36

    private var topBarHidden: Bool { hideReviewerBars || hideTopReviewerBar }
    private var bottomBarHidden: Bool { hideReviewerBars || hideBottomReviewerBar }

    private var topBackground: Color {
        topBarHidden || matchBothReviewerBars || matchTopReviewerBar ? cardBackground : .black
    }

    private var bottomBackground: Color {
        bottomBarHidden || matchBothReviewerBars || matchBottomReviewerBar ? cardBackground : .black
    }

    private var menuIsTemporary: Bool { topBarHidden || hideReviewerTopControls }

    private var cardBackground: Color {
        Self.cardBackground(for: session, palette: palette)
    }

    static func cardBackground(for session: ReviewSession, palette: Palette) -> Color {
        switch session.resolvedMode {
        case .native:
            return palette.surface
        case .html:
            return session.cardChromeColor == .clear ? palette.background : session.cardChromeColor
        }
    }

    private func reviewerBar(landscape: Bool) -> some View {
        ZStack {
            if !hideReviewerTopControls {
                HStack(spacing: 16) {
                    ReviewUndoButton(session: session, shortcutEnabled: keyboardActive)
                    ReviewRedoButton(session: session, shortcutEnabled: keyboardActive)
                }

                if !landscape {
                    HStack {
                        reviewerBackButton
                        Spacer()
                    }
                    .padding(.horizontal, 12)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .buttonStyle(.plain)
        .background(topBackground, ignoresSafeAreaEdges: .top)
        .foregroundStyle(topBackground == .black || session.cardChromeIsDark ? .white : palette.textPrimary)
    }

    private var reviewerBackButton: some View {
        Button(action: onDismiss) {
            Image(systemName: "chevron.backward")
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .accessibilityLabel("Back")
        .disabled(session.isAdvancing)
    }

    private var landscapeNavigation: some View {
        HStack(spacing: 0) {
            reviewerBackButton
            if reviewerSettingsContent != nil {
                Button {
                    settleSettingsPage(at: 1)
                } label: {
                    Image(systemName: "gearshape")
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("Review settings")
                .disabled(!keyboardActive || session.isAdvancing)
            }
        }
        .buttonStyle(.plain)
    }

    private var landscapeNavigationOverlay: some View {
        GeometryReader { geometry in
            ZStack(alignment: .topLeading) {
                if keyboardActive {
                    cornerTapTarget(
                        showLandscapeNavigation ? "Hide reviewer navigation" : "Show reviewer navigation",
                        width: landscapeCornerWidth(in: geometry),
                        height: min(76, geometry.size.height)
                    ) {
                        withAnimation(AmgiMotion.quick) {
                            showHiddenMenu = false
                            showLandscapeNavigation.toggle()
                        }
                    }
                }
                if showLandscapeNavigation {
                    landscapeNavigation
                        .foregroundStyle(palette.textPrimary)
                        .background(palette.surfaceElevated, in: Capsule())
                        .padding(.leading, 8)
                        .padding(.top, 4)
                        .transition(.opacity)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }

    private func landscapeCornerWidth(in geometry: GeometryProxy) -> CGFloat {
        min(112, geometry.size.width / 6)
    }

    private func cornerTapTarget(_ label: String, width: CGFloat, height: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Color.clear
                .frame(width: width, height: height)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    private func cardActionsOverlay(landscape: Bool) -> some View {
        let temporary = landscape || menuIsTemporary
        return GeometryReader { geometry in
            ZStack(alignment: .topTrailing) {
                if temporary && keyboardActive {
                    cornerTapTarget(
                        showHiddenMenu ? "Hide reviewer menu" : "Show reviewer menu",
                        width: landscape ? landscapeCornerWidth(in: geometry) : geometry.size.width / 3,
                        height: min(landscape ? 76 : 120, geometry.size.height)
                    ) {
                        withAnimation(AmgiMotion.quick) {
                            showLandscapeNavigation = false
                            showHiddenMenu.toggle()
                        }
                    }
                }

                if !temporary || showHiddenMenu {
                    CardActionsMenu(
                        session: session,
                        cardActions: cardActions,
                        destination: $destination,
                        confirmDeleteNote: $confirmDeleteNote,
                        onShowRenderMode: { showRenderMode = true },
                        popoverPresented: $hiddenMenuPresented
                    )
                    .background(landscape || topBarHidden ? palette.surfaceElevated : .clear, in: Circle())
                    .offset(y: landscape ? 4 : topBarHidden ? 8 : (visibleTopBarHeight - 44) / 2)
                    .padding(.trailing, landscape || topBarHidden ? 8 : 12)
                    .transition(.opacity)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
        }
    }

    private func resetHiddenMenu() {
        hiddenMenuPresented = false
        showHiddenMenu = false
        showLandscapeNavigation = false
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
    let landscape: Bool

    @Environment(\.palette) private var palette
    @State private var rating: Rating?
    @State private var feedbackTap: Int?

    var body: some View {
        ZStack {
            if let rating {
                Image(systemName: rating == .again ? "xmark" : "checkmark")
                    .font(.system(size: 24, weight: .heavy))
                    .foregroundStyle(rating.reviewColor(in: palette))
                    .transition(.opacity)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onChange(of: session.answerTapCount) { _, tap in
            feedbackTap = tap
            var transaction = Transaction(animation: nil)
            transaction.disablesAnimations = true
            withTransaction(transaction) {
                rating = session.tappedRating
            }
        }
        .task(id: feedbackTap) {
            guard feedbackTap != nil else { return }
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
        .onChange(of: landscape) { clearFeedback() }
        .onChange(of: session.answerError) { _, error in
            if error != nil { clearFeedback() }
        }
        .onChange(of: session.undoneCount) { clearFeedback() }
    }

    private func clearFeedback() {
        feedbackTap = nil
        rating = nil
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
                .contentShape(Rectangle())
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
                .contentShape(Rectangle())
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
    @Binding var popoverPresented: Bool
    @State private var deferredAction: (() -> Void)?
    @State private var popoverDeleteConfirmation = false

    @Environment(\.palette) private var palette
    @Dependency(\.rwkvClient) private var rwkv

    var body: some View {
        Button {
            popoverPresented = true
        } label: {
            menuLabel
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Card actions")
        .popover(isPresented: $popoverPresented, arrowEdge: .top) {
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
                    popoverDeleteConfirmation = false
                    action?()
                }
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
                    popoverPresented = false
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
                    confirmDeleteNote: $popoverDeleteConfirmation,
                    arrangement: .reviewerSecondary,
                    onSetDueDate: { presentAfterMenuCloses($0) },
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
        deferredAction = action
        popoverPresented = false
    }

    /// A card action is now the step Undo reverts.
    private func refreshUndo(_ shouldAdvance: Bool) {
        popoverPresented = false
        if shouldAdvance {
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
        hideTopReviewerBar: false,
        hideBottomReviewerBar: false,
        openLinksExternally: true,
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
        hideTopReviewerBar: false,
        hideBottomReviewerBar: false,
        openLinksExternally: true,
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
        hideTopReviewerBar: false,
        hideBottomReviewerBar: false,
        openLinksExternally: true,
        showNextReviewTime: true,
        destination: .constant(nil),
        onDismiss: {}
    )
}
#endif
