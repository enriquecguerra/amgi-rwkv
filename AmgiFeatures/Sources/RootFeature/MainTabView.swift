//
//  MainTabView.swift
//  RootFeature
//
//  Created by Vladimir Gusev on 27.03.2026.
//

import AppCore
import AnkiKit
import DecksFeature
import ReaderFeature
import ReviewFeature
import SettingsFeature
import StatsFeature
import SwiftUI
import SyncFeature
import Theme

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
    @Environment(\.palette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            TabView(selection: $selection) {
                Tab("Today", systemImage: "graduationcap", value: MainTab.today) {
                    tabPage {
                        StudyLandingView(onSelectDeck: openReviewer)
                    }
                }
                Tab("Library", systemImage: "rectangle.stack", value: MainTab.library) {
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
            .allowsHitTesting(activeReviewDeckId == nil)
            .accessibilityHidden(activeReviewDeckId != nil)

            if let deckId = activeReviewDeckId {
                reviewerOverlay(deckId: deckId)
            }
        }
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

    private func reviewerOverlay(deckId: DeckID) -> some View {
        GeometryReader { geometry in
            let progress = min(1, max(0, reviewExitProgress))
            Color.black
                .opacity(reduceMotion ? 0 : Double(1 - progress) * 0.14)
                .ignoresSafeArea(.container)
                .allowsHitTesting(false)
            ReviewView(deckId: deckId, onExitPan: updateReviewerExit, onDismiss: closeReviewer)
                .id(deckId)
                .background(palette.background.ignoresSafeArea(.container))
                .mask {
                    RoundedRectangle(cornerRadius: reduceMotion ? 0 : min(28, progress * 110))
                        .ignoresSafeArea(.container)
                }
                .scaleEffect(reduceMotion ? 1 : 1 - progress * 0.025, anchor: .leading)
                .shadow(color: .black.opacity(reduceMotion ? 0 : Double(progress) * 0.36), radius: 18, x: -5)
                .offset(x: reviewExitProgress * geometry.size.width)
        }
        .transition(.asymmetric(insertion: reduceMotion ? .opacity : .move(edge: .trailing), removal: .identity))
        .zIndex(1)
    }

    private var reviewerSpring: Animation {
        reduceMotion ? .easeOut(duration: 0.14) : .spring(duration: 0.32, bounce: 0.02)
    }

    private func openReviewer(_ deckId: DeckID) {
        guard activeReviewDeckId == nil else { return }
        reviewExitProgress = 0
        withAnimation(reviewerSpring) { activeReviewDeckId = deckId }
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
                .navigationBarTitleDisplayMode(.large)
        }
    }
}
