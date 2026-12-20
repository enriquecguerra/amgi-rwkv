//
//  MainTabView.swift
//  RootFeature
//
//  Created by Vladimir Gusev on 27.03.2026.
//

import AppCore
import AnkiKit
import DecksFeature
import ReviewFeature
import SettingsFeature
import StatsFeature
import SwiftUI
import SyncFeature

/// Root tab bar. Pure layout: each tab wraps a feature view in a
/// `NavigationStack`. `refreshID` (bumped by the host after sync / import /
/// review) triggers a Stats reload. Library and Today reload via the
/// collection store's generation. The host owns I/O and sync.
struct MainTabView: View {
    let refreshID: UUID
    let onImport: () -> Void
    @Binding var requestedReviewDeckId: DeckID?
    let onReviewEnded: () -> Void
    let onStudyRefresh: () -> Void
    let onManualRefresh: () -> Void

    @Environment(\.startSync) private var startSync
    @Environment(\.blocksStudyRefresh) private var blocksStudyRefresh
    @Environment(\.scenePhase) private var scenePhase

    private enum MainTab: Hashable {
        case today, library, stats, settings
    }

    @State private var selection: MainTab = .today
    @State private var activeReviewDeckId: DeckID?
    @State private var reviewExitProgress: CGFloat = 0
    @State private var isOpeningReviewer = false
    @State private var didStartReviewerTransition = false
    @State private var openingCardBackground: Color?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var shouldRefreshStudyCounts: Bool {
        scenePhase == .active && !blocksStudyRefresh && activeReviewDeckId == nil
            && (selection == .today || selection == .library)
    }

    var body: some View {
        let coverage = reviewerCoverage
        let backgroundTravel = reduceMotion ? 0 : -0.20 * coverage
        ZStack {
            TabView(selection: $selection) {
                Tab(value: MainTab.today) {
                    tabPage {
                        StudyLandingView(onSelectDeck: openReviewer)
                            .toolbarRole(.editor)
                    }
                } label: {
                    Label {
                        Text("Today")
                    } icon: {
                        Image("AmgiTabToday", bundle: .main)
                    }
                }
                Tab(value: MainTab.library) {
                    tabPage {
                        DeckListView(onStartReview: openReviewer, onImport: onImport)
                            .toolbarRole(.editor)
                    }
                } label: {
                    Label {
                        Text("Decks")
                    } icon: {
                        Image("AmgiTabDecks", bundle: .main)
                    }
                }
                Tab("Stats", systemImage: "chart.xyaxis.line", value: MainTab.stats) {
                    tabPage {
                        StatsDashboardView(refreshID: refreshID)
                    }
                }
                Tab("Settings", systemImage: "gearshape", value: MainTab.settings) {
                    tabPage {
                        SettingsView(onSwitchProfile: { await switchProfile(to: $0) })
                            // Leading collapsed title, matching Today and Decks.
                            .toolbarRole(.editor)
                    }
                }
            }
            .visualEffect { content, geometry in
                content.offset(x: geometry.size.width * backgroundTravel)
            }
            .opacity(reduceMotion ? 1 : 1 - Double(coverage) * 0.14)
            .allowsHitTesting(activeReviewDeckId == nil)
            .accessibilityHidden(activeReviewDeckId != nil)

            reviewerOverlay
        }
        #if canImport(UIKit)
        .background {
            ReviewerOrientationBridge(isReviewing: activeReviewDeckId != nil && !isOpeningReviewer)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
        #endif
        .environment(\.reviewerSettingsContent, { AnyView(ReviewSettingsView()) })
        .task(id: shouldRefreshStudyCounts) {
            guard shouldRefreshStudyCounts else { return }
            while !Task.isCancelled {
                do { try await Task.sleep(for: ReviewPreferences.queueRefreshInterval) } catch { return }
                guard !Task.isCancelled, shouldRefreshStudyCounts else { return }
                onStudyRefresh()
            }
        }
        .task(id: activeReviewDeckId) {
            guard let deckId = activeReviewDeckId else { return }
            // If a renderer is slow, show the reviewer’s progress or retry UI.
            do { try await Task.sleep(for: .milliseconds(1500)) } catch { return }
            revealReviewer(deckId)
        }
        .onChange(of: requestedReviewDeckId, initial: true) { _, deckId in
            guard let deckId else { return }
            requestedReviewDeckId = nil
            guard activeReviewDeckId == nil else { return }
            selection = .today
            openReviewer(deckId)
        }
        .background {
            Button("Settings") {
                if activeReviewDeckId == nil { selection = .settings }
            }
                .keyboardShortcut(",", modifiers: .command)
                .opacity(0)
                .accessibilityHidden(true)
        }
    }

    private var reviewerOverlay: some View {
        GeometryReader { geometry in
            if let deckId = activeReviewDeckId {
                let width = geometry.size.width + geometry.safeAreaInsets.leading + geometry.safeAreaInsets.trailing
                let progress = min(1, max(0, reviewExitProgress))
                ReviewView(
                    deckId: deckId,
                    isOpening: isOpeningReviewer,
                    onFirstContentReady: { color in revealReviewer(deckId, cardBackground: color) },
                    onExitPan: updateReviewerExit,
                    onDismiss: closeReviewer
                )
                .id(deckId)
                .overlay(alignment: .top) {
                    if isOpeningReviewer, let openingCardBackground {
                        let inset = geometry.safeAreaInsets.top
                        openingCardBackground
                            .frame(height: inset)
                            .ignoresSafeArea(.container, edges: .horizontal)
                            .offset(y: -inset)
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                            .transition(.identity)
                    }
                }
                .visualEffect { content, _ in
                    content.offset(x: reduceMotion ? 0 : progress * width)
                }
                .opacity(reduceMotion ? 1 - Double(progress) : 1)
                .transition(.identity)
            }
        }
        .allowsHitTesting(activeReviewDeckId != nil && !isOpeningReviewer)
        .accessibilityHidden(isOpeningReviewer)
        .zIndex(1)
    }

    private var reviewerCoverage: CGFloat {
        activeReviewDeckId == nil ? 0 : 1 - min(1, max(0, reviewExitProgress))
    }

    private var reviewerTransition: Animation {
        reduceMotion
            ? .easeOut(duration: 0.14)
            : .timingCurve(0.24, 0.78, 0.26, 1, duration: 0.40)
    }

    private func openReviewer(_ deckId: DeckID) {
        guard activeReviewDeckId == nil else { return }
        // Mount and prepare the first card offscreen before moving either page.
        reviewExitProgress = 1
        isOpeningReviewer = true
        didStartReviewerTransition = false
        openingCardBackground = nil
        activeReviewDeckId = deckId
    }

    private func revealReviewer(_ deckId: DeckID, cardBackground: Color? = nil) {
        guard activeReviewDeckId == deckId, isOpeningReviewer else { return }
        // The timeout can show progress first. Paint the strip when the card reports its color.
        if let cardBackground { openingCardBackground = cardBackground }
        guard !didStartReviewerTransition else { return }
        didStartReviewerTransition = true
        withAnimation(reviewerTransition) {
            reviewExitProgress = 0
        } completion: {
            if activeReviewDeckId == deckId {
                isOpeningReviewer = false
                openingCardBackground = nil
            }
        }
    }

    private func updateReviewerExit(progress: CGFloat, settled: Bool) {
        guard activeReviewDeckId != nil else { return }
        if settled {
            if progress == 1 { closeReviewer() }
            else { withAnimation(reviewerTransition) { reviewExitProgress = 0 } }
        } else {
            reviewExitProgress = progress
        }
    }

    private func closeReviewer() {
        guard let deckId = activeReviewDeckId else { return }
        withAnimation(reviewerTransition) {
            reviewExitProgress = 1
        } completion: {
            guard activeReviewDeckId == deckId else { return }
            activeReviewDeckId = nil
            reviewExitProgress = 0
            onReviewEnded()
        }
    }

    private func tabPage<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        NavigationStack {
            content()
                .modifier(CollectionToolbar(
                    onSwitchProfile: { await switchProfile(to: $0) },
                    onSync: { startSync() },
                    onRefresh: {
                        guard !blocksStudyRefresh else { return }
                        onManualRefresh()
                    },
                    refreshDisabled: blocksStudyRefresh
                ))
        }
    }
}
