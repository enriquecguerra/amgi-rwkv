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
            onRetry: { Task { await reloadStats() } },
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
        .task(id: query) { await reloadStats() }
        .task(id: streakQuery) { await model.loadStreak(search: search) }
        .refreshable {
            await reloadStats()
            await model.loadStreak(search: search)
        }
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

    func reloadStats() async {
        await model.loadStats(search: search, days: period.days)
        await model.loadCalibration(search: search, days: period.days)
        // The add-on's whole history is a period of 0.
        await memorised.update(search: search, days: period == .all ? 0 : period.days)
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
