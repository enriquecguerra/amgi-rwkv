//
//  StatsDashboardContent.swift
//  StatsFeature
//
//  Created by Vladimir Gusev on 10.08.2026.
//

import SwiftUI
import Theme
import UI
import StatsCharts
import AnkiKit

struct StatsDashboardContent: View {

    enum State {
        case loading
        case loaded(GraphsSnapshot)
        case failed(String)
    }

    let state: State
    let period: StatsPeriod
    let selectedDeck: DeckInfo?
    let decks: [DeckInfo]
    let onSelectDeck: (DeckInfo?) -> Void
    let onSelectPeriod: (StatsPeriod) -> Void
    let onRetry: () -> Void
    var onPullRefresh: (() async -> Void)? = nil
    let streak: StreakSummary?
    let isRefreshing: Bool
    var calibration: CalibrationLoadState = .notRequested
    var onShowCalibration: () -> Void = {}
    var onCancelCalibration: () -> Void = {}
    /// The Memorized graph; nil in previews.
    var memorised: MemorisedModel?

    var body: some View {
        ScrollView {
            LazyVStack(spacing: AmgiSpacing.lg) {
                filters

                if let streak {
                    StreakCard(streak: streak.days, comparison: streak.comparison)
                }

                switch state {
                case .loading:
                    ProgressView("Loading statistics...").padding(.top, 40)
                case .failed(let message):
                    ContentUnavailableView {
                        Label("Couldn't Load Stats", systemImage: "exclamationmark.triangle")
                    } description: {
                        Text(message)
                    } actions: {
                        Button("Try Again") { onRetry() }
                    }
                case .loaded(let graphs):
                    charts(graphs)
                }
            }
            .padding(.horizontal, AmgiSpacing.screenHorizontal)
            .padding(.vertical, AmgiSpacing.lg)
        }
        .refreshable {
            if let onPullRefresh {
                await onPullRefresh()
            }
        }
    }

    // MARK: - Filters

    private var filters: some View {
        HStack(spacing: AmgiSpacing.md) {
            deckMenu
            periodMenu
            if isRefreshing {
                ProgressView()
                    .controlSize(.small)
                    .accessibilityLabel("Updating statistics")
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var deckSelectionBinding: Binding<DeckID?> {
        Binding(
            get: { selectedDeck?.id },
            set: { newID in
                guard let newID else {
                    onSelectDeck(nil)
                    return
                }
                onSelectDeck(decks.first(where: { $0.id == newID }))
            }
        )
    }

    private var periodSelectionBinding: Binding<StatsPeriod> {
        Binding(
            get: { period },
            set: { onSelectPeriod($0) }
        )
    }

    private var deckMenu: some View {
        Menu {
            Picker("Deck", selection: deckSelectionBinding) {
                Text("Whole Collection").tag(DeckID?.none)
                ForEach(decks) { deck in
                    Text(deck.name).tag(DeckID?.some(deck.id))
                }
            }
        } label: {
            filterCapsule(
                icon: "rectangle.stack",
                label: selectedDeck?.name ?? "Collection"
            )
        }
        .accessibilityLabel("Deck filter")
        .accessibilityValue(selectedDeck?.name ?? "Whole collection")
    }

    private var periodMenu: some View {
        Menu {
            Picker("Time Period", selection: periodSelectionBinding) {
                ForEach(StatsPeriod.allCases, id: \.self) { p in
                    Text(p.rawValue).tag(p)
                }
            }
        } label: {
            filterCapsule(
                icon: "calendar",
                label: period.shortLabel
            )
        }
        .accessibilityLabel("Time period")
        .accessibilityValue(period.rawValue)
    }

    private func filterCapsule(icon: String, label: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .amgiFont(.caption)
                .accessibilityHidden(true)
            Text(label)
                .fontWeight(.medium)
                .lineLimit(1)
            Image(systemName: "chevron.up.chevron.down")
                .font(.system(size: 8))
                .accessibilityHidden(true)
        }
        .amgiFont(.body)
        .amgiCapsuleControl()
    }

    // MARK: - Charts

    @ViewBuilder
    private func charts(_ graphs: GraphsSnapshot) -> some View {
        StatsChartStack(graphs: graphs, period: period)
        // The desktop add-on's FSRS category: calibration, then UM+.
        CalibrationChart(
            state: calibration,
            isTruncated: period != .all,
            onShow: onShowCalibration,
            onIncreaseDateRange: { onSelectPeriod(.all) },
            onCancel: onCancelCalibration
        )
        UmPlusChart(
            state: calibration,
            isTruncated: period != .all,
            onShow: onShowCalibration,
            onIncreaseDateRange: { onSelectPeriod(.all) },
            onCancel: onCancelCalibration
        )
        if let memorised {
            MemorisedSection(
                model: memorised,
                truncated: period != .all,
                onIncreaseRange: { onSelectPeriod(.all) }
            )
        }
    }
}

// MARK: - Previews

#if DEBUG
#Preview("Loaded") {
    StatsDashboardContent(
        state: .loaded(.sample), period: .month, selectedDeck: nil,
        decks: [], onSelectDeck: { _ in }, onSelectPeriod: { _ in }, onRetry: {},
        streak: StreakSummary(days: 36, comparison: 4), isRefreshing: false
    )
}

#Preview("Refreshing") {
    StatsDashboardContent(
        state: .loaded(.sample), period: .year, selectedDeck: nil,
        decks: [], onSelectDeck: { _ in }, onSelectPeriod: { _ in }, onRetry: {},
        streak: StreakSummary(days: 3, comparison: -7), isRefreshing: true
    )
}

#Preview("Loading") {
    StatsDashboardContent(
        state: .loading, period: .month, selectedDeck: nil,
        decks: [], onSelectDeck: { _ in }, onSelectPeriod: { _ in }, onRetry: {},
        streak: nil, isRefreshing: false
    )
}

#Preview("Failed") {
    StatsDashboardContent(
        state: .failed("The collection is locked."), period: .month,
        selectedDeck: nil, decks: [], onSelectDeck: { _ in }, onSelectPeriod: { _ in }, onRetry: {},
        streak: nil, isRefreshing: false
    )
}
#endif
