//
//  StatsDashboardModel.swift
//  StatsFeature
//
//  Created by Vladimir Gusev on 27.06.2026.
//

import AppCore
import AnkiClients
import AnkiKit
import Dependencies
import Foundation
import StatsCharts

@Observable
@MainActor
final class StatsDashboardModel {
    var state: StatsDashboardContent.State = .loading
    private(set) var isRefreshing = false
    var decks: [DeckInfo] = []

    private(set) var streak: StreakSummary?

    /// The calibration and UM+ graphs auto-load for the active search and
    /// period so the charts display immediately without a manual gate.
    private(set) var calibration: CalibrationLoadState = .notRequested
    private var calibrationRequested = true
    @ObservationIgnored private var calibrationRequestID = 0
    @ObservationIgnored private var refreshCounter = 0

    @ObservationIgnored @Dependency(\.statsClient) private var statsClient
    @ObservationIgnored @Dependency(\.deckClient) private var deckClient
    @ObservationIgnored @Dependency(\.rwkvClient) private var rwkvClient

    func loadDecks() async {
        decks = (try? await deckClient.fetchAll()) ?? []
    }

    func loadStreak(search: String) async {
        guard let graphs = try? await statsClient.fetchGraphs(search, StreakSummary.window) else {
            streak = nil
            return
        }
        guard !Task.isCancelled else { return }
        streak = StreakSummary(reviews: graphs.reviews.count)
    }

    /// "Show?": load the calibration graphs now and on later changes.
    func showCalibration(search: String, days: Int) async {
        calibrationRequested = true
        await loadCalibration(search: search, days: days)
    }

    /// The add-on's `fsrsCalibrationStats` / `rwkvCalibrationStats`: reads
    /// both models' historical predictions for the search, generating
    /// missing RWKV ones first (with progress).
    func loadCalibration(search: String, days: Int) async {
        guard calibrationRequested else { return }
        calibrationRequestID += 1
        let reqID = calibrationRequestID
        if case .loaded = calibration {
            // Keep the previous plot visible while updating for the new period.
        } else {
            calibration = .loading(nil)
        }
        let polling = Task { [weak self] in
            while !Task.isCancelled {
                guard let client = self?.rwkvClient else { return }
                let progress = await client.calibrationProgress()
                guard !Task.isCancelled, let self, reqID == self.calibrationRequestID else { return }
                if case .loading = self.calibration {
                    self.calibration = .loading(progress)
                }
                try? await Task.sleep(for: .milliseconds(250))
            }
        }
        defer { polling.cancel() }
        do {
            let report = try await statsClient.fetchCalibration(search, days, true)
            guard !Task.isCancelled, reqID == calibrationRequestID else { return }
            calibration = .loaded(report)
        } catch is CancellationError {
            return
        } catch {
            guard !Task.isCancelled, reqID == calibrationRequestID else { return }
            calibration = .failed(error.localizedDescription)
        }
    }

    /// Stops generating RWKV calibration data; the graphs then show what
    /// exists.
    func cancelCalibration() {
        Task { await rwkvClient.cancelCalibration() }
    }

    func loadStats(search: String, days: Int, showRefreshSpinner: Bool = true) async {
        await AppSignpost.measure("StatsLoad") {
            await loadStatsBody(search: search, days: days, showRefreshSpinner: showRefreshSpinner)
        }
    }

    private func loadStatsBody(search: String, days: Int, showRefreshSpinner: Bool) async {
        let shouldShowRefresh: Bool
        if case .loaded = state {
            shouldShowRefresh = showRefreshSpinner
        } else {
            state = .loading
            shouldShowRefresh = false
        }
        if shouldShowRefresh {
            refreshCounter += 1
            isRefreshing = true
        }
        defer {
            if shouldShowRefresh {
                refreshCounter = max(0, refreshCounter - 1)
                isRefreshing = refreshCounter > 0
            }
        }
        await fetchGraphs(GraphsKey(search: search, days: days), quiet: false)
    }

    // MARK: - RWKV retry (the desktop's `WithGraphData.svelte`)

    /// While RWKV's scores are pending, the graphs show FSRS values and are
    /// fetched again after `rwkvStatsRetryDelay`, at most
    /// `rwkvStatsMaxRetries` times per search and period.
    @ObservationIgnored var rwkvStatsRetryDelay: Duration = .seconds(2)
    static let rwkvStatsMaxRetries = 30
    @ObservationIgnored private var activeGraphsRequest = 0
    @ObservationIgnored private var rwkvStatsRetryKey: GraphsKey?
    @ObservationIgnored private var rwkvStatsRetryCount = 0
    @ObservationIgnored private var rwkvStatsRetryTask: Task<Void, Never>?

    /// `scheduleSourceDataUpdate` + `updateSourceData`. A quiet fetch (a
    /// retry) keeps the graphs on screen if it fails, as the desktop does.
    private func fetchGraphs(_ key: GraphsKey, quiet: Bool) async {
        resetRwkvStatsRetry(for: key)
        activeGraphsRequest += 1
        let request = activeGraphsRequest
        do {
            let graphs = try await statsClient.fetchGraphs(key.search, key.days)
            guard !Task.isCancelled, request == activeGraphsRequest else { return }
            state = .loaded(graphs)
            handleRwkvStatsRetry(key, request: request, pending: graphs.rwkvStatsPending)
        } catch is CancellationError {
            return
        } catch {
            guard !Task.isCancelled, request == activeGraphsRequest, !quiet else { return }
            state = .failed(error.localizedDescription)
        }
    }

    /// `resetRwkvStatsRetryForKey`.
    private func resetRwkvStatsRetry(for key: GraphsKey) {
        guard rwkvStatsRetryKey != key else { return }
        rwkvStatsRetryTask?.cancel()
        rwkvStatsRetryTask = nil
        rwkvStatsRetryKey = key
        rwkvStatsRetryCount = 0
    }

    /// `handleRwkvStatsRetry`.
    private func handleRwkvStatsRetry(_ key: GraphsKey, request: Int, pending: Bool) {
        resetRwkvStatsRetry(for: key)
        guard pending else {
            rwkvStatsRetryTask?.cancel()
            rwkvStatsRetryTask = nil
            rwkvStatsRetryCount = 0
            return
        }
        guard rwkvStatsRetryTask == nil, rwkvStatsRetryCount < Self.rwkvStatsMaxRetries else { return }
        rwkvStatsRetryCount += 1
        let delay = rwkvStatsRetryDelay
        rwkvStatsRetryTask = Task { [weak self] in
            try? await Task.sleep(for: delay)
            guard !Task.isCancelled, let self else { return }
            self.rwkvStatsRetryTask = nil
            // A newer fetch (another search or period, or a refresh) owns
            // the graphs now.
            guard request == self.activeGraphsRequest else { return }
            await self.fetchGraphs(key, quiet: true)
        }
    }
}

/// `graphDataKey`: the search and period a graphs fetch is for.
private struct GraphsKey: Equatable {
    let search: String
    let days: Int
}
