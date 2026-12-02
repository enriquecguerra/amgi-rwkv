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

    @Environment(\.startSync) private var startSync

    private enum MainTab: Hashable {
        case today, library, stats, settings
    }

    @State private var selection: MainTab = .today
    @State private var activeReviewDeckId: DeckID?
    @State private var reviewExitProgress: CGFloat = 0
    @State private var isOpeningReviewer = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let backgroundTravel = reduceMotion ? 0 : -0.24 * reviewerCoverage
        ZStack {
            TabView(selection: $selection) {
                Tab("Today", systemImage: "graduationcap", value: MainTab.today) {
                    tabPage {
                        StudyLandingView(onSelectDeck: openReviewer)
                    }
                }
                Tab("Decks", systemImage: "rectangle.stack", value: MainTab.library) {
                    tabPage {
                        DeckListView(onStartReview: openReviewer)
                    }
                }
                Tab("Stats", systemImage: "chart.bar", value: MainTab.stats) {
                    tabPage {
                        StatsDashboardView(refreshID: refreshID)
                    }
                }
                Tab("Settings", systemImage: "gearshape", value: MainTab.settings) {
                    tabPage {
                        SettingsView(onSwitchProfile: { await switchProfile(to: $0) })
                    }
                }
            }
            .visualEffect { content, geometry in
                content.offset(x: geometry.size.width * backgroundTravel)
            }
            .allowsHitTesting(activeReviewDeckId == nil)
            .accessibilityHidden(activeReviewDeckId != nil)

            reviewerOverlay
        }
        #if canImport(UIKit)
        .background {
            ReviewerOrientationBridge(isReviewing: activeReviewDeckId != nil)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
        #endif
        .environment(\.reviewerSettingsContent, { AnyView(ReviewSettingsView()) })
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
                ZStack {
                    Color.black
                        .opacity(reduceMotion ? 0 : Double(1 - progress) * 0.14)
                        .ignoresSafeArea(.container)
                        .transition(.opacity)
                        .allowsHitTesting(false)
                    ReviewView(
                        deckId: deckId,
                        isOpening: isOpeningReviewer,
                        onExitPan: updateReviewerExit,
                        onDismiss: closeReviewer
                    )
                        .id(deckId)
                        .offset(x: reviewExitProgress * width)
                        .transition(.asymmetric(insertion: reduceMotion ? .opacity : .offset(x: width), removal: .identity))
                }
            }
        }
        .allowsHitTesting(activeReviewDeckId != nil)
        .zIndex(1)
    }

    private var reviewerCoverage: CGFloat {
        activeReviewDeckId == nil ? 0 : 1 - min(1, max(0, reviewExitProgress))
    }

    private var reviewerSpring: Animation {
        reduceMotion ? .easeOut(duration: 0.14) : .easeOut(duration: 0.36)
    }

    private func openReviewer(_ deckId: DeckID) {
        guard activeReviewDeckId == nil else { return }
        reviewExitProgress = 0
        // Hold the status bar inset steady until the horizontal entry settles.
        isOpeningReviewer = true
        withAnimation(reviewerSpring) {
            activeReviewDeckId = deckId
        } completion: {
            if activeReviewDeckId == deckId { isOpeningReviewer = false }
        }
    }

    private func updateReviewerExit(progress: CGFloat, settled: Bool) {
        guard activeReviewDeckId != nil else { return }
        if settled {
            if progress == 1 { closeReviewer() }
            else { withAnimation(reviewerSpring) { reviewExitProgress = 0 } }
        } else {
            reviewExitProgress = progress
        }
    }

    private func closeReviewer() {
        guard let deckId = activeReviewDeckId else { return }
        withAnimation(reviewerSpring) {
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
                    onImport: onImport
                ))
        }
    }
}
