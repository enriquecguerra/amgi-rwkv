//
//  RootView.swift
//  RootFeature
//
//  Created by Vladimir Gusev on 29.08.2026.
//

public import SwiftUI
import AppCore
import AppShared
import Theme
import UI
import AnkiKit
import AnkiServices
import Dependencies
import Foundation
import Sharing
import SyncFeature

/// The app's whole view composition. The host target supplies only `@main`.
///
/// Owns the routing between onboarding, the tab bar, and the startup-error
/// screen; the cross-cutting flows above the tabs (sync and deck import); and the root chrome (`.themedRoot()`, the app font, the
/// profile re-id, the deep link, the scene-phase widget refresh).
public struct RootView: View {
    public init() {}

    @Shared(.onboardingCompleted) private var onboardingCompleted
    @Environment(\.scenePhase) private var scenePhase
    @Shared(.appStorage(AppearancePreferences.Keys.appFont))
    private var appFontRaw: String = AppFont.system.rawValue

    @Dependency(\.collectionStore) private var store
    @Dependency(\.schedulerService) private var scheduler
    @Bindable private var accountStore = AccountStore.shared

    @State private var pendingReviewDeckId: DeckID?
    @State private var showImport = false
    @State private var refreshID = UUID()
    @State private var lastLoad = Date()
    @State private var didEnterBackground = false
    @State private var backgroundedAt: Date?
    @State private var showLaunchOverlay = true
    @State private var launchID = UUID()
    @State private var focusStarFrame: CGRect = .zero
    @State private var focusGlowTrigger = 0
    @AppStorage(StudyPresentationPreferences.todayLayoutKey)
    private var todayLayout = StudyPresentationPreferences.TodayLayout.ring

    private var isLaunchOverlayVisible: Bool {
        showLaunchOverlay && onboardingCompleted && AmgiRoot.startupError == nil
    }

    public var body: some View {
        ZStack {
            routed
                // Rebuild the entire view tree when the active profile changes.
                // Every screen holds state derived from the previously open
                // collection. `.id(_:)` sets identity for `routed` and its
                // subtree only, so `pendingReviewDeckId` needs the explicit clear
                // below.
                .id(accountStore.selectedID)
                .environment(\.focusLaunchOverlayActive, isLaunchOverlayVisible)
                .environment(\.focusGlowTrigger, focusGlowTrigger)
                .onPreferenceChange(FocusStarFramePreferenceKey.self) { frame in
                    if frame.width > 1 && frame.height > 1 {
                        focusStarFrame = frame
                    }
                }

            if isLaunchOverlayVisible {
                AmgiLaunchOverlay(
                    glidableToFocus: todayLayout == .focus,
                    targetStarFrame: $focusStarFrame,
                    onHandoff: {
                        focusGlowTrigger += 1
                    },
                    onComplete: {
                        showLaunchOverlay = false
                    }
                )
                .id(launchID)
                .zIndex(50)
            }
        }
            .onChange(of: accountStore.selectedID) {
                pendingReviewDeckId = nil
                refreshRwkvCounts()
            }
            .onChange(of: scenePhase, initial: true) { _, newPhase in
                let scheduler = scheduler
                if newPhase == .active {
                    if didEnterBackground {
                        didEnterBackground = false
                        if let bg = backgroundedAt, Date().timeIntervalSince(bg) > 15 * 60 {
                            launchID = UUID()
                            showLaunchOverlay = true
                        }
                        backgroundedAt = nil
                        refreshIfDayRolledOver()
                    }
                    Task { await writeWidgetSnapshot() }
                    // Warm RWKV's model state before the user starts a review,
                    // then refresh deck counts, which include RWKV-Instant's
                    // admissions only once the model is ready.
                    refreshRwkvCounts()
                } else if newPhase == .background {
                    didEnterBackground = true
                    backgroundedAt = Date()
                    // So the next launch restores instead of replaying history.
                    Task.detached(priority: .utility) { try? scheduler.saveRwkvState() }
                }
            }
            .onOpenURL { url in
                guard url.scheme == "amgi",
                      url.host == "review",
                      let deckIdStr = URLComponents(url: url, resolvingAgainstBaseURL: false)?
                          .queryItems?.first(where: { $0.name == "deckId" })?.value,
                      let deckId = Int64(deckIdStr)
                else { return }
                pendingReviewDeckId = DeckID(deckId)
            }
            .amgiPageBackground()
            .themedRoot()
            .environment(\.appFont, AppFont(rawValue: appFontRaw) ?? .system)
    }

    @ViewBuilder
    private var routed: some View {
        if let startupError = AmgiRoot.startupError {
            StartupErrorView(message: startupError)
        } else if onboardingCompleted {
            main
        } else {
            OnboardingView()
        }
    }

    private func refreshIfDayRolledOver() {
        let now = Date()
        guard AnkiDay.shouldRefreshOnResume(
            lastLoad: lastLoad, now: now,
            rolloverHour: WidgetSnapshotStore.read(deckId: 0)?.forecast?.rolloverHour
        ) else { return }
        lastLoad = now
        store.invalidateAll()
        refreshID = UUID()
    }

    private func refreshRwkvCounts() {
        guard onboardingCompleted else { return }
        let profileID = accountStore.selectedID
        let scheduler = scheduler
        let store = store
        Task.detached(priority: .utility) {
            guard let result = try? scheduler.prepareRwkv(), result.active && result.ready else { return }
            await MainActor.run {
                guard AccountStore.shared.selectedID == profileID else { return }
                store.invalidateAll()
            }
        }
    }

    private var main: some View {
        MainTabView(
            refreshID: refreshID,
            onImport: { showImport = true },
            requestedReviewDeckId: $pendingReviewDeckId,
            onReviewEnded: {
                store.invalidateAll()
                refreshID = UUID()
            },
            onStudyRefresh: { store.invalidateAll() },
            onManualRefresh: {
                store.invalidateAll()
                refreshID = UUID()
                refreshRwkvCounts()
            }
        )
        .alert(
            "Couldn't switch profile",
            isPresented: $accountStore.hasSwitchFailure
        ) {
            Button("OK", role: .cancel) { accountStore.switchFailure = nil }
        } message: {
            Text(accountStore.switchFailure ?? "")
        }
        // still drives the tabs not yet on CollectionStore
        .syncFlow(
            onFinished: { refreshID = UUID() },
            onSuccess: {
                refreshID = UUID()
                refreshRwkvCounts()
            }
        )
        .deckImport(isPresented: $showImport) {
            store.invalidateAll()
            refreshID = UUID()
        }
    }
}
