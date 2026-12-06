//
//  StatsDashboardView.swift
//  StatsFeature
//
//  Created by Vladimir Gusev on 10.08.2026.
//

package import SwiftUI
import AppCore
import Theme
import UI
import StatsCharts
import AnkiKit
import AnkiClients
import Dependencies

package struct StatsDashboardView: View {

    private let refreshID: UUID?

    @State private var model = StatsDashboardModel()
    @State private var memorised = MemorisedModel()
    @AppStorage(StudyPresentationPreferences.statsDefaultPeriodKey)
    private var defaultPeriod = StudyPresentationPreferences.resumeLastPeriod
    @AppStorage(StudyPresentationPreferences.statsLastPeriodKey) private var lastPeriod = StatsPeriod.month.rawValue
    @State private var selectedPeriod: StatsPeriod?
    @State private var selectedDeck: DeckInfo?

    package init(refreshID: UUID? = nil) {
        self.refreshID = refreshID
    }

    package var body: some View {
        StatsDashboardContent(
            state: model.state,
            period: period,
            selectedDeck: selectedDeck,
            decks: model.decks,
            onSelectDeck: { selectedDeck = $0 },
            onSelectPeriod: {
                selectedPeriod = $0
                lastPeriod = $0.rawValue
            },
            onRetry: { Task { await reloadStats(showRefreshSpinner: true) } },
            onPullRefresh: { await pullRefresh() },
            streak: model.streak,
            isRefreshing: model.isRefreshing,
            calibration: model.calibration,
            onShowCalibration: { Task { await model.showCalibration(search: search, days: period.days) } },
            onCancelCalibration: { model.cancelCalibration() },
            memorised: memorised
        )
        .scrollContentBackground(.hidden)
        .amgiPageBackground()
        .navigationTitle("Statistics")
        .onChange(of: defaultPeriod) { _, _ in selectedPeriod = nil }
        .task(id: refreshID) { await model.loadDecks() }
        .task(id: query) { await reloadStats(showRefreshSpinner: true) }
        .task(id: streakQuery) { await model.loadStreak(search: search) }
    }
}

private struct StatsQuery: Equatable {
    let refreshID: UUID?
    let periodDays: Int
    let deckName: String?
}

private struct StreakQuery: Equatable {
    let refreshID: UUID?
    let deckName: String?
}

private extension StatsDashboardView {
    var period: StatsPeriod {
        selectedPeriod ?? StatsPeriod(rawValue: defaultPeriod)
            ?? StatsPeriod(rawValue: lastPeriod) ?? .month
    }

    var query: StatsQuery {
        StatsQuery(
            refreshID: refreshID,
            periodDays: period.days,
            deckName: selectedDeck?.name
        )
    }

    var streakQuery: StreakQuery {
        StreakQuery(refreshID: refreshID, deckName: selectedDeck?.name)
    }

    var search: String {
        selectedDeck.map { DeckSearch.term($0.name) } ?? ""
    }

    func reloadStats(showRefreshSpinner: Bool) async {
        let currentSearch = search
        let currentDays = period.days
        let memorisedDays = period == .all ? 0 : currentDays
        await model.loadStats(search: currentSearch, days: currentDays, showRefreshSpinner: showRefreshSpinner)
        guard !Task.isCancelled else { return }
        // Run heavy calibration and memorized replays asynchronously so primary
        // statistics and pull-to-refresh never block or stall.
        async let cal: Void = model.loadCalibration(search: currentSearch, days: currentDays)
        async let mem: Void = memorised.update(search: currentSearch, days: memorisedDays)
        _ = await (cal, mem)
    }

    func pullRefresh() async {
        let startedAt = ContinuousClock.now
        let currentSearch = search
        let currentDays = period.days
        let memorisedDays = period == .all ? 0 : currentDays
        async let stats: Void = model.loadStats(search: currentSearch, days: currentDays, showRefreshSpinner: false)
        async let streak: Void = model.loadStreak(search: currentSearch)
        _ = await (stats, streak)
        // Give UIRefreshControl enough time to complete its release transition
        // cleanly on fast periods (e.g. 1D) without leaving the large title stretched.
        let elapsed = ContinuousClock.now - startedAt
        let minimumDuration = Duration.milliseconds(300)
        if elapsed < minimumDuration {
            try? await Task.sleep(for: minimumDuration - elapsed)
        }
        // Refresh heavy replays outside UIRefreshControl's lifetime so the
        // refresh indicator always settles promptly.
        Task {
            await model.loadCalibration(search: currentSearch, days: currentDays)
        }
        Task {
            await memorised.update(search: currentSearch, days: memorisedDays, forceReload: true)
        }
    }
}

// MARK: - Preview

#if DEBUG
#Preview {
    let _ = prepareDependencies {
        $0.statsClient = .previewValue
        $0.deckClient = .previewValue
    }
    NavigationStack {
        StatsDashboardView()
    }
}
#endif
