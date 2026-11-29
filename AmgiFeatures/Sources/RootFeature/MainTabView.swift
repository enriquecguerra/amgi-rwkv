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
    @State private var todayReviewDeckId: DeckID?
    @State private var libraryReviewActive = false

    var body: some View {
        TabView(selection: $selection) {
            Tab("Today", systemImage: "graduationcap", value: MainTab.today) {
                tabPage {
                    StudyLandingView { todayReviewDeckId = $0 }
                        .navigationDestination(item: $todayReviewDeckId) { deckId in
                            ReviewView(deckId: deckId) { todayReviewDeckId = nil }
                        }
                        .onChange(of: todayReviewDeckId) { previous, current in
                            if previous != nil, current == nil { onReviewEnded() }
                        }
                }
            }
            Tab("Library", systemImage: "rectangle.stack", value: MainTab.library) {
                tabPage {
                    DeckListView(
                        onReviewActiveChanged: { libraryReviewActive = $0 },
                        onReviewEnded: onReviewEnded
                    )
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
        .environment(\.reviewerSettingsContent, { AnyView(ReviewSettingsView()) })
        .onChange(of: requestedReviewDeckId, initial: true) { _, deckId in
            guard let deckId else { return }
            requestedReviewDeckId = nil
            guard todayReviewDeckId == nil, !libraryReviewActive else { return }
            selection = .today
            todayReviewDeckId = deckId
        }
        .background {
            Button("Settings") {
                if todayReviewDeckId == nil && !libraryReviewActive { selection = .settings }
            }
                .keyboardShortcut(",", modifiers: .command)
                .opacity(0)
                .accessibilityHidden(true)
        }
    }

    private func tabPage<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        NavigationStack {
            content()
                .modifier(CollectionToolbar(
                    onSwitchProfile: { await switchProfile(to: $0) },
                    onSync: { startSync() },
                    onImport: onImport,
                    suppressActions: todayReviewDeckId != nil || libraryReviewActive
                ))
                .navigationBarTitleDisplayMode(.large)
        }
    }
}
