//
//  DeckConfigSections.swift
//  DecksFeature
//
//  Created by Vladimir Gusev on 14.05.2026.
//

import SwiftUI
import Theme
import AnkiKit

// Section structs for the deck-options Form. Each is dedicated so SwiftUI can
// skip its body when its inputs don't change — e.g. tapping a Stepper in
// Daily Limits doesn't force the FSRS Weights TextField to re-evaluate.
// Bindings are scoped to exactly the @State each section reads/writes;
// everything else is `let`.

struct PresetSection: View {
    let presetOptions: [DeckConfigsForUpdate.ConfigWithExtra]
    let selectedPresetID: DeckConfigID
    let selectedPresetName: String
    let presetUseCount: Int
    let canDeletePreset: Bool
    let isPresetMutating: Bool
    let hasLoadedConfig: Bool
    let onSelect: (DeckConfig) -> Void
    let onAdd: () -> Void
    let onClone: () -> Void
    let onRename: () -> Void
    let onDelete: () -> Void

    @Environment(\.palette) private var palette

    var body: some View {
        Section("Preset") {
            DeckOptionMenu("Preset", selection: Binding(
                get: { selectedPresetID },
                set: { newID in
                    guard newID != selectedPresetID,
                          let target = presetOptions.first(where: { $0.config.id == newID })?.config
                    else { return }
                    onSelect(target)
                }
            ), options: presetOptions.map { ($0.config.id, $0.config.name) }, fallbackLabel: selectedPresetName)
            .disabled(isPresetMutating || presetOptions.isEmpty)

            LabeledContent("Used by") {
                Text("\(presetUseCount) deck\(presetUseCount == 1 ? "" : "s")")
                    .foregroundStyle(palette.textSecondary)
            }

            Menu {
                Button { onAdd() } label: {
                    Label("Add Preset…", systemImage: "plus")
                }
                Button { onClone() } label: {
                    Label("Clone Preset…", systemImage: "plus.square.on.square")
                }
                .disabled(!hasLoadedConfig)
                Button { onRename() } label: {
                    Label("Rename Preset…", systemImage: "pencil")
                }
                .disabled(!hasLoadedConfig)
                Button(role: .destructive) { onDelete() } label: {
                    Label("Delete Preset", systemImage: "trash")
                }
                .disabled(!canDeletePreset)
            } label: {
                if isPresetMutating {
                    HStack { ProgressView().controlSize(.small); Text("Working…") }
                } else {
                    Label("Manage Preset", systemImage: "slider.horizontal.below.rectangle")
                }
            }
            .disabled(isPresetMutating)
        }
    }
}

struct DailyLimitsSection: View {
    @Binding var newLimitScope: DailyLimitScope
    @Binding var newCardsPerDay: Int32
    @Binding var reviewLimitScope: DailyLimitScope
    @Binding var reviewsPerDay: Int32
    @Binding var newCardsIgnoreReviewLimit: Bool
    @Binding var sameDayReviewsIgnoreReviewLimit: Bool
    @Binding var applyAllParentLimits: Bool

    var body: some View {
        Section("Daily Limits") {
            scopePicker("New cards limit", selection: $newLimitScope)
            DeckOptionNumberField("New cards/day", value: $newCardsPerDay, in: 0...9999)
            scopePicker("Reviews limit", selection: $reviewLimitScope)
            DeckOptionNumberField("Reviews/day", value: $reviewsPerDay, in: 0...9999)
            Toggle("New cards ignore review limit", isOn: $newCardsIgnoreReviewLimit)
            Toggle("Same-day reviews ignore review limit", isOn: $sameDayReviewsIgnoreReviewLimit)
            Toggle("Apply all parent limits", isOn: $applyAllParentLimits)
        }
    }

    private func scopePicker(_ title: String, selection: Binding<DailyLimitScope>) -> some View {
        DeckOptionMenu(title, selection: selection, options: DailyLimitScope.allCases.map { ($0, $0.title) })
    }
}

struct NewCardsSection: View {
    @Binding var learningStepsText: String
    @Binding var graduatingGoodDays: Int32
    @Binding var graduatingEasyDays: Int32

    var body: some View {
        Section("New Cards") {
            LabeledContent("Learning steps") {
                TextField("1m 10m", text: $learningStepsText)
                    .multilineTextAlignment(.trailing)
                    .amgiFont(.body, .monospaced)
                    .frame(minWidth: 52)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
            }
            DeckOptionNumberField("Graduating interval", value: $graduatingGoodDays, in: 1...36500, unit: "days")
            DeckOptionNumberField("Easy interval", value: $graduatingEasyDays, in: 1...36500, unit: "days")
        }
    }
}

struct LapsesSection: View {
    @Binding var relearningStepsText: String
    @Binding var leechThreshold: Int32
    @Binding var leechAction: LeechAction
    @Binding var leechOnlyIfYoung: Bool

    var body: some View {
        Section("Lapses") {
            LabeledContent("Relearning steps") {
                TextField("10m", text: $relearningStepsText)
                    .multilineTextAlignment(.trailing)
                    .amgiFont(.body, .monospaced)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
            }
            DeckOptionNumberField("Leech threshold", value: $leechThreshold, in: 1...9999)
            Picker("Leech action", selection: $leechAction) {
                Text("Suspend card").tag(LeechAction.suspend)
                Text("Tag only").tag(LeechAction.tagOnly)
            }
            if leechAction == .suspend {
                Toggle("Only mark if young again", isOn: $leechOnlyIfYoung)
            }
        }
    }
}

struct OrderSection: View {
    @Binding var newCardInsertOrder: NewCardInsertOrder
    @Binding var newCardGatherPriority: NewCardGatherPriority
    @Binding var newCardSortOrder: NewCardSortOrder
    @Binding var newMix: ReviewMix
    @Binding var reviewOrder: ReviewCardOrder
    @Binding var interdayLearningMix: ReviewMix
    @Binding var intradayLearningMix: ReviewMix
    /// FSRS relabels the ease orders as difficulty orders.
    let fsrsEnabled: Bool

    var body: some View {
        Section("Order") {
            DeckOptionMenu("New card insert order", selection: $newCardInsertOrder, options: [
                (NewCardInsertOrder.due, "Sequential (oldest first)"),
                (NewCardInsertOrder.random, "Random")
            ])
            DeckOptionMenu("New gather priority", selection: $newCardGatherPriority, options: gatherOptions)
            DeckOptionMenu("New card sort order", selection: $newCardSortOrder, options: [
                (NewCardSortOrder.template, "Card template, then gather order"),
                (NewCardSortOrder.noSort, "Gather order"),
                (NewCardSortOrder.templateThenRandom, "Card template, then random"),
                (NewCardSortOrder.randomNoteThenTemplate, "Random note, then template"),
                (NewCardSortOrder.randomCard, "Random")
            ])
            DeckOptionMenu("New/review mix", selection: $newMix, options: [
                (ReviewMix.mixWithReviews, "Mix with reviews"),
                (ReviewMix.afterReviews, "After reviews"),
                (ReviewMix.beforeReviews, "Before reviews")
            ])
            DeckOptionMenu("Review order", selection: $reviewOrder, options: [
                (ReviewCardOrder.day, "Mixed by day"),
                (ReviewCardOrder.dayThenDeck, "Day, then deck"),
                (ReviewCardOrder.deckThenDay, "Deck, then day"),
                (ReviewCardOrder.intervalsAscending, "Intervals — ascending"),
                (ReviewCardOrder.intervalsDescending, "Intervals — descending"),
                (ReviewCardOrder.easeAscending, easeAscendingLabel),
                (ReviewCardOrder.easeDescending, easeDescendingLabel),
                (ReviewCardOrder.retrievabilityAscending, "Retrievability — ascending"),
                (ReviewCardOrder.retrievabilityDescending, "Retrievability — descending"),
                (ReviewCardOrder.relativeOverdueness, "Relative overdueness"),
                (ReviewCardOrder.random, "Random"),
                (ReviewCardOrder.added, "Order added"),
                (ReviewCardOrder.reverseAdded, "Latest added first")
            ])
            DeckOptionMenu("Interday learning mix", selection: $interdayLearningMix, options: [
                (ReviewMix.mixWithReviews, "Mix with reviews"),
                (ReviewMix.afterReviews, "After reviews"),
                (ReviewMix.beforeReviews, "Before reviews")
            ])
            DeckOptionMenu("Intraday learning/review order", selection: $intradayLearningMix, options: [
                (ReviewMix.mixWithReviews, "Mix with reviews"),
                (ReviewMix.afterReviews, "After reviews"),
                (ReviewMix.beforeReviews, "Before reviews")
            ])
        }
    }

    private var gatherOptions: [(NewCardGatherPriority, String)] {
        var options: [(NewCardGatherPriority, String)] = [
            (.deck, "Deck"),
            (.deckThenRandomNotes, "Deck, then random notes"),
            (.lowestPosition, "Position — lowest first"),
            (.highestPosition, "Position — highest first"),
            (.randomNotes, "Random notes"),
            (.randomCards, "Random cards"),
            (.descendingRetrievability, "Descending retrievability (RWKV)"),
            (.ascendingRetrievability, "Ascending retrievability (RWKV)")
        ]
        if newCardGatherPriority == .noteFieldAscending {
            options.append((.noteFieldAscending, "Note field ascending (set on desktop)"))
        }
        if newCardGatherPriority == .noteFieldDescending {
            options.append((.noteFieldDescending, "Note field descending (set on desktop)"))
        }
        return options
    }

    private var easeAscendingLabel: String {
        fsrsEnabled ? "Difficult cards first" : "Ease — ascending"
    }

    private var easeDescendingLabel: String {
        fsrsEnabled ? "Easy cards first" : "Ease — descending"
    }
}

struct BurySection: View {
    @Binding var buryNew: Bool
    @Binding var buryReviews: Bool
    @Binding var buryInterdayLearning: Bool

    var body: some View {
        Section("Bury siblings") {
            Toggle("Bury new siblings", isOn: $buryNew)
            Toggle("Bury review siblings", isOn: $buryReviews)
            Toggle("Bury interday-learning siblings", isOn: $buryInterdayLearning)
        }
    }
}

struct TimerSection: View {
    @Binding var showTimer: Bool
    @Binding var capAnswerTimeToSecs: Int32
    @Binding var stopTimerOnAnswer: Bool

    var body: some View {
        Section("Answer timer") {
            Toggle("Show answer timer", isOn: $showTimer)
            // TimerOptions.svelte's 1–7200.
            DeckOptionNumberField("Max answer seconds", value: $capAnswerTimeToSecs, in: 1...7200)
            Toggle("Stop timer on answer", isOn: $stopTimerOnAnswer)
        }
    }
}

struct AutoAdvanceSection: View {
    @Binding var secondsToShowQuestion: Double
    @Binding var secondsToShowAnswer: Double
    @Binding var questionAction: QuestionAction
    @Binding var answerAction: AnswerAction

    var body: some View {
        Section("Auto-advance") {
            LabeledSlider(
                label: "Seconds to show question",
                value: $secondsToShowQuestion,
                in: 0...60,
                step: 0.5,
                valueText: String(format: "%.1f s", secondsToShowQuestion)
            )
            LabeledSlider(
                label: "Seconds to show answer",
                value: $secondsToShowAnswer,
                in: 0...60,
                step: 0.5,
                valueText: String(format: "%.1f s", secondsToShowAnswer)
            )
            Picker("After question", selection: $questionAction) {
                Text("Show answer").tag(QuestionAction.showAnswer)
                Text("Show reminder").tag(QuestionAction.showReminder)
            }
            .disabled(secondsToShowQuestion == 0)
            Picker("After answer", selection: $answerAction) {
                Text("Bury card").tag(AnswerAction.buryCard)
                Text("Answer Again").tag(AnswerAction.answerAgain)
                Text("Answer Hard").tag(AnswerAction.answerHard)
                Text("Answer Good").tag(AnswerAction.answerGood)
                Text("Show reminder").tag(AnswerAction.showReminder)
            }
            .disabled(secondsToShowAnswer == 0)
            Text("Set a delay above zero to enable the corresponding action.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }
}

struct AdvancedSection: View {
    let fsrsEnabled: Bool
    @Binding var maximumReviewIntervalDays: Int32
    @Binding var intervalMultiplierPercent: Double
    @Binding var hardMultiplierPercent: Double
    @Binding var easyMultiplierPercent: Double
    @Binding var disableAutoplay: Bool
    @Binding var waitForAudio: Bool

    var body: some View {
        // As on the desktop, the SM-2 multipliers are hidden under FSRS.
        Section(fsrsEnabled ? "Advanced" : "Advanced (SM-2)") {
            DeckOptionNumberField("Maximum review interval", value: $maximumReviewIntervalDays, in: 1...36500, unit: "days")
            if !fsrsEnabled {
                LabeledSlider(
                    label: "Interval multiplier",
                    value: $intervalMultiplierPercent,
                    in: 50...200,
                    step: 1,
                    valueText: "\(Int(intervalMultiplierPercent))%"
                )
                LabeledSlider(
                    label: "Hard multiplier",
                    value: $hardMultiplierPercent,
                    in: 50...130,
                    step: 1,
                    valueText: "\(Int(hardMultiplierPercent))%"
                )
                LabeledSlider(
                    label: "Easy multiplier",
                    value: $easyMultiplierPercent,
                    in: 100...500,
                    step: 1,
                    valueText: "\(Int(easyMultiplierPercent))%"
                )
            }
            Toggle("Disable autoplay audio", isOn: $disableAutoplay)
            Toggle("Wait for audio before answering", isOn: $waitForAudio)
        }
    }
}

struct SchedulerSection: View {
    @Binding var fsrsEnabled: Bool
    let scheduler: SchedulerChoice
    let dueDateScheduler: SchedulerChoice
    let onSelectScheduler: (SchedulerChoice) -> Void
    let onSelectDueDateScheduler: (SchedulerChoice) -> Void
    let canApplyToAllPresets: Bool
    let onApplyToAllPresets: () -> Void

    var body: some View {
        Section {
            Toggle("Enable FSRS", isOn: $fsrsEnabled)
        } header: {
            Text("Collection scheduling")
        } footer: {
            Text("Applies to the entire collection. When off, Anki uses legacy scheduling for presets that don’t use RWKV.")
        }
        Section {
            DeckOptionMenu("Review scheduler", selection: Binding(
                get: { scheduler },
                set: { onSelectScheduler($0) }
            ), options: Self.choices(SchedulerChoice.reviewChoices, showing: scheduler).map { ($0, $0.title) })
            if scheduler == .rwkvInstant {
                DeckOptionMenu("Fallback due-date scheduler", selection: Binding(
                    get: { dueDateScheduler },
                    set: { onSelectDueDateScheduler($0) }
                ), options: Self.choices(SchedulerChoice.dueDateChoices, showing: dueDateScheduler).map { ($0, $0.title) })
            }
        } header: {
            Text("This preset")
        } footer: {
            if scheduler == .rwkvInstant {
                Text("RWKV-Instant prioritizes reviews. \(dueDateScheduler.title) supplies due dates for this preset.")
            } else {
                Text("\(scheduler.title) supplies the review schedule for this preset. Choosing a scheduler enables FSRS collection-wide.")
            }
        }
        if canApplyToAllPresets {
            Section("All presets") {
                Button {
                    onApplyToAllPresets()
                } label: {
                    Label("Apply Schedule to All Presets…", systemImage: "doc.on.doc")
                }
            }
        }
    }

    /// Legacy FSRS-4/5 presets keep showing their current value.
    private static func choices(_ base: [SchedulerChoice], showing current: SchedulerChoice) -> [SchedulerChoice] {
        base.contains(current) ? base : [current] + base
    }
}

struct RwkvSection: View {
    let instantEnabled: Bool
    let curveEnabled: Bool
    @Binding var minimumReviewsPerDay: Int32
    @Binding var candidateRefreshEnabled: Bool
    @Binding var refreshInterval: Int32
    @Binding var minInterveningReviews: Int32
    @Binding var minElapsedSecs: Int32
    @Binding var enforceGradeOrder: Bool
    let canRebuildState: Bool
    let hasUnsavedChanges: Bool
    let isRebuildingState: Bool
    let isRecomputingCalibration: Bool
    let calibrationProgress: RwkvCalibrationProgress?
    let onRebuildState: () -> Void
    let onRecomputeCalibration: () -> Void
    let onCancelCalibration: () -> Void
    let onCompareWithFsrs: () -> Void

    /// The desktop's `rwkvActionInProgress`.
    private var isBusy: Bool { isRebuildingState || isRecomputingCalibration }

    var body: some View {
        if instantEnabled {
            Section {
                DeckOptionNumberField("Minimum reviews per day", value: $minimumReviewsPerDay, in: 0...9999)
                Toggle("Use faster, approximate queue updates", isOn: $candidateRefreshEnabled)
                DeckOptionNumberField("Update queue every", value: $refreshInterval, in: 1...10_000, unit: "answers")
            } header: {
                Text("RWKV-Instant")
            } footer: {
                Text("Instant picks review cards by predicted recall, ignoring scheduled due dates. RWKV runs on this device; setting a daily review limit is recommended.")
            }
            Section {
                DeckOptionNumberField("Minimum reviews between repeats", value: $minInterveningReviews, in: 0...10_000)
                DeckOptionNumberField("Minimum seconds between repeats", value: $minElapsedSecs, in: 0...86_400)
            } header: {
                Text("Same-day repeats")
            } footer: {
                Text("Both minimums must be met before RWKV repeats a card. Set either to 0 to remove it.")
            }
        }
        if curveEnabled {
            Section {
                Toggle("Enforce Again ≤ Hard ≤ Good ≤ Easy intervals", isOn: $enforceGradeOrder)
            } header: {
                Text("RWKV-Curve")
            } footer: {
                Text("Curve replaces FSRS answer intervals with RWKV ones, computed on this device.")
            }
        }
        if canRebuildState, instantEnabled || curveEnabled {
            Section {
                Button(action: onRebuildState) {
                    if isRebuildingState {
                        HStack { ProgressView().controlSize(.small); Text("Rebuilding RWKV state…") }
                    } else {
                        Text("Rebuild RWKV State")
                    }
                }
                .disabled(isBusy || hasUnsavedChanges)
                Button(action: onRecomputeCalibration) {
                    if isRecomputingCalibration {
                        HStack { ProgressView().controlSize(.small); Text("Calculating Calibration Graph Data...") }
                    } else {
                        Text("Calculate Calibration Graph Data")
                    }
                }
                .disabled(isBusy || hasUnsavedChanges)
                if isBusy, let calibrationProgress {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(calibrationProgress.label)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        if let fraction = calibrationProgress.fraction {
                            ProgressView(value: fraction)
                        }
                    }
                }
                if isRecomputingCalibration {
                    Button("Cancel", role: .cancel, action: onCancelCalibration)
                }
                Button(action: onCompareWithFsrs) {
                    Label("Compare RWKV with FSRS", systemImage: "chart.line.uptrend.xyaxis")
                }
                .disabled(isBusy)
            } header: {
                Text("RWKV maintenance")
            } footer: {
                if hasUnsavedChanges {
                    Text("Save your deck options and reopen this screen before running maintenance.")
                } else {
                    Text("Rebuild RWKV State replays your review history and rebuilds historical RWKV and FSRS predictions. Calculate Calibration Graph Data updates the RWKV predictions used by the graph.")
                }
            }
        }
    }
}

struct FsrsSection: View {
    let fsrsEnabled: Bool
    let fsrsVersion: FsrsVersion
    let paramsLabel: String
    let defaultParamSearch: String
    @Binding var desiredRetentionPercent: Double
    @Binding var deckDesiredRetentionPercent: Double?
    @Binding var historicalRetentionPercent: Double
    @Binding var fsrsHealthCheck: Bool
    @Binding var fsrsReschedule: Bool
    @Binding var fsrsMinimumIntervalSecs: Int
    @Binding var fsrsWeightsText: String
    @Binding var fsrsParamSearch: String
    @Binding var fsrsEvaluationSearch: String
    @Binding var fsrs7IncludeSameDayReviews: Bool
    @Binding var fsrs7SchedulingPenaltiesEnabled: Bool
    @Binding var dynamicDesiredRetentionEnabled: Bool
    @Binding var dynamicDesiredRetentionClamp: Bool
    let dynamicDesiredRetentionStatus: DynamicDesiredRetentionPolicy.Status
    let onOpenDynamicDesiredRetentionPlot: () -> Void
    let isOptimizingFsrs: Bool
    let isCheckingHealth: Bool
    let isCheckingSameDayDecision: Bool
    /// The running (or last) FSRS job's progress.
    let computeProgress: FsrsComputeProgress?
    let onCheckHealth: () -> Void
    let onOptimizeCurrent: () -> Void
    let onCheckSameDayDecision: () -> Void
    let onCancelOptimize: () -> Void
    let onOpenSimulatorReview: () -> Void
    let onOpenSimulatorWorkload: () -> Void
    let onOptimizeAll: () -> Void
    /// `ParamsInput`'s blur check of the params field.
    let onCommitWeights: () -> Void

    @Environment(\.palette) private var palette
    @FocusState private var weightsFocused: Bool

    /// The desktop's `computing`: one FSRS job at a time.
    private var isComputing: Bool {
        isOptimizingFsrs || isCheckingHealth || isCheckingSameDayDecision
    }

    /// The desktop's progress line under the optimize buttons: the running
    /// job's progress, then the reviews the last one used.
    @ViewBuilder
    private var computeProgressRow: some View {
        if isComputing, let computeProgress {
            VStack(alignment: .leading, spacing: 4) {
                Text(computeProgress.text)
                    .amgiFont(.caption)
                    .foregroundStyle(palette.textSecondary)
                if let percent = computeProgress.percent {
                    ProgressView(value: percent, total: 100)
                }
            }
        } else if !isComputing, let computeProgress {
            Text(computeProgress.reviewsText)
                .amgiFont(.caption)
                .foregroundStyle(palette.textSecondary)
        }
    }

    var body: some View {
        Section("FSRS") {
            LabeledSlider(
                label: "Desired retention (preset)",
                value: $desiredRetentionPercent,
                in: 10...99,
                step: 1,
                valueText: "\(Int(desiredRetentionPercent))%"
            )
            // The desktop's "This deck" tab: an override for this deck only.
            Toggle("Different desired retention for this deck", isOn: Binding(
                get: { deckDesiredRetentionPercent != nil },
                set: { deckDesiredRetentionPercent = $0 ? (deckDesiredRetentionPercent ?? desiredRetentionPercent) : nil }
            ))
            if let deckRetention = deckDesiredRetentionPercent {
                LabeledSlider(
                    label: "Desired retention (this deck)",
                    value: Binding(
                        get: { deckRetention },
                        set: { deckDesiredRetentionPercent = $0 }
                    ),
                    in: 10...99,
                    step: 1,
                    valueText: "\(Int(deckRetention))%"
                )
            }
            LabeledSlider(
                label: "Historical retention",
                value: $historicalRetentionPercent,
                // AdvancedOptions.svelte's 50–100%.
                in: 50...100,
                step: 1,
                valueText: "\(Int(historicalRetentionPercent))%"
            )
            Toggle("Reschedule cards on change", isOn: $fsrsReschedule)
            if fsrsReschedule {
                Text("Depending on your desired retention, this can result in a large number of cards becoming due, so is not recommended when first switching from SM-2. Use this option sparingly, as it will add a review entry to each of your cards, and increase the size of your collection.")
                    .amgiFont(.caption)
                    .foregroundStyle(palette.warning)
            }
            Toggle("Run FSRS health check on save", isOn: $fsrsHealthCheck)

            if fsrsEnabled {
                Picker("Minimum interval", selection: $fsrsMinimumIntervalSecs) {
                    ForEach(Self.minimumIntervalOptions(showing: fsrsMinimumIntervalSecs), id: \.self) { secs in
                        Text(Self.formatInterval(secs)).tag(secs)
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text(paramsLabel).amgiFont(.body)
                    TextField(
                        "Empty uses the default parameters",
                        text: $fsrsWeightsText,
                        axis: .vertical
                    )
                    .lineLimit(2...6)
                    .amgiFont(.caption, .monospaced)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .focused($weightsFocused)
                    .onChange(of: weightsFocused) { _, focused in
                        if !focused { onCommitWeights() }
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Optimize search filter").amgiFont(.body)
                    TextField(defaultParamSearch, text: $fsrsParamSearch)
                        .amgiFont(.caption, .monospaced)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Evaluation search filter").amgiFont(.body)
                    TextField("Same as the optimize search", text: $fsrsEvaluationSearch)
                        .amgiFont(.caption, .monospaced)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                }

                if fsrsVersion == .seven {
                    Toggle("Include same-day reviews in FSRS-7", isOn: $fsrs7IncludeSameDayReviews)
                    Toggle("Use scheduling penalties in FSRS-7 optimization", isOn: $fsrs7SchedulingPenaltiesEnabled)
                    // `checkSameDayDecision`; Cancel while it runs.
                    if isCheckingSameDayDecision {
                        Button(role: .cancel, action: onCancelOptimize) {
                            HStack {
                                ProgressView().controlSize(.small)
                                Text("Cancel")
                            }
                        }
                    } else {
                        Button("Same-day reviews: Help Me Decide", action: onCheckSameDayDecision)
                            .disabled(isComputing)
                    }
                    Toggle("Dynamic DR (ADR)", isOn: $dynamicDesiredRetentionEnabled)
                    if dynamicDesiredRetentionEnabled {
                        Toggle("Clamp unsupported dynamic DR targets", isOn: $dynamicDesiredRetentionClamp)
                        Text("Optimize the parameters to fit the dynamic DR model.")
                            .amgiFont(.caption)
                            .foregroundStyle(palette.textSecondary)
                        dynamicDesiredRetentionActions
                    }
                }

                Button(action: onOptimizeCurrent) {
                    HStack {
                        if isOptimizingFsrs { ProgressView().controlSize(.small) }
                        Text(isOptimizingFsrs ? "Optimizing…" : "Optimize Weights")
                    }
                }
                .disabled(isComputing)

                if isOptimizingFsrs {
                    Button("Cancel", role: .cancel, action: onCancelOptimize)
                }

                // As on the desktop, the running check turns into Cancel.
                if isCheckingHealth {
                    Button("Cancel", role: .cancel, action: onCancelOptimize)
                } else {
                    Button("Check Health", action: onCheckHealth)
                        .disabled(isComputing)
                }

                computeProgressRow

                Button(action: onOpenSimulatorReview) {
                    Label("Open FSRS Simulator", systemImage: "chart.line.uptrend.xyaxis")
                }
                .disabled(isOptimizingFsrs)

                Button(action: onOpenSimulatorWorkload) {
                    Label("Help Me Decide (Workload)", systemImage: "scale.3d")
                }
                .disabled(isOptimizingFsrs)

                Button(action: onOptimizeAll) {
                    HStack {
                        if isOptimizingFsrs { ProgressView().controlSize(.small) }
                        Text("Optimize All Presets")
                    }
                }
                .disabled(isOptimizingFsrs)
            }
        }
    }
}

struct CollectionSchedulingSection: View {
    let fsrsEnabled: Bool
    let instantEnabled: Bool
    @Binding var loadBalancerEnabled: Bool
    @Binding var fsrsShortTermWithStepsEnabled: Bool
    @Binding var fsrsLearningQueuesDisabled: Bool
    @Binding var reviewFuzzEnabled: Bool
    @Binding var reviewFuzzBase: Double
    @Binding var reviewFuzzFactorShort: Double
    @Binding var reviewFuzzFactorMid: Double
    @Binding var reviewFuzzFactorLong: Double

    var body: some View {
        Section {
            Toggle("Enable load balancer", isOn: $loadBalancerEnabled)
            if fsrsEnabled || instantEnabled {
                Toggle("Allow same-day review for (re)learning steps", isOn: $fsrsShortTermWithStepsEnabled)
            }
            if fsrsEnabled {
                Toggle("Skip learning/relearning queues with FSRS/RWKV", isOn: $fsrsLearningQueuesDisabled)
            }
            Toggle("Enable review fuzz", isOn: $reviewFuzzEnabled)
            LabeledSlider(
                label: "Base fuzz (days)",
                value: $reviewFuzzBase,
                in: 0...10,
                step: 0.1,
                valueText: String(format: "%.1f", reviewFuzzBase)
            )
            LabeledSlider(
                label: "Fuzz factor (2.5–7 days)",
                value: $reviewFuzzFactorShort,
                in: 0...1,
                step: 0.01,
                valueText: Self.percent(reviewFuzzFactorShort)
            )
            LabeledSlider(
                label: "Fuzz factor (7–20 days)",
                value: $reviewFuzzFactorMid,
                in: 0...1,
                step: 0.01,
                valueText: Self.percent(reviewFuzzFactorMid)
            )
            LabeledSlider(
                label: "Fuzz factor (20+ days)",
                value: $reviewFuzzFactorLong,
                in: 0...1,
                step: 0.01,
                valueText: Self.percent(reviewFuzzFactorLong)
            )
        } header: {
            Text("Scheduling (all presets)")
        } footer: {
            Text("These settings apply to every preset in the collection. The load balancer spreads day-based reviews within the fuzz range to smooth out the workload.")
        }
    }

    private static func percent(_ fraction: Double) -> String {
        "\(Int((fraction * 100).rounded()))%"
    }
}

struct EasyDaysSection: View {
    let fsrsEnabled: Bool
    @Binding var easyDayPercentages: [Double]

    @Environment(\.palette) private var palette

    var body: some View {
        // FSRS interprets these as per-weekday workload multipliers; only
        // shown when FSRS is enabled, matching Anki desktop's gating.
        Section {
            if fsrsEnabled {
                ForEach(0..<7, id: \.self) { idx in
                    // The desktop's three positions; the scheduler reads 1.0
                    // as Normal, 0.0 as Minimum and anything else as Reduced.
                    Picker(Self.weekdayLabel(idx), selection: $easyDayPercentages[idx]) {
                        Text("Normal").tag(100.0)
                        Text("Reduced").tag(50.0)
                        Text("Minimum").tag(0.0)
                        if ![0.0, 50.0, 100.0].contains(easyDayPercentages[idx]) {
                            Text("Reduced (\(Int(easyDayPercentages[idx].rounded()))%)").tag(easyDayPercentages[idx])
                        }
                    }
                }
            } else {
                Text("Enable FSRS to configure Easy Days.")
                    .foregroundStyle(palette.textSecondary)
            }
        } header: {
            Text("Easy Days")
        } footer: {
            Text("Reduced and Minimum days get fewer reviews, moved to the days around them. Minimum keeps only the reviews that can't be moved.")
        }
    }
}

struct ApplySection: View {
    @Binding var applyToChildren: Bool

    var body: some View {
        Section {
            Toggle("Apply to subdecks", isOn: $applyToChildren)
        } footer: {
            Text("Settings will be applied to this deck and any nested subdecks that share its preset.")
        }
    }
}

/// Direct numeric entry for options whose ranges make stepping impractical.
private struct DeckOptionNumberField: View {
    let title: String
    @Binding var value: Int32
    let range: ClosedRange<Int32>
    let unit: String?
    @FocusState private var focused: Bool
    @State private var isBlank = false
    @Environment(\.palette) private var palette

    init(_ title: String, value: Binding<Int32>, in range: ClosedRange<Int32>, unit: String? = nil) {
        self.title = title
        self._value = value
        self.range = range
        self.unit = unit
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: AmgiSpacing.sm) {
            Text(title)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: AmgiSpacing.xs) {
                TextField("", text: input)
                    #if os(iOS)
                    .keyboardType(.numberPad)
                    #endif
                    .multilineTextAlignment(.trailing)
                    .amgiFont(.body, .monospaced)
                    .accessibilityLabel(Text(title))
                    .frame(width: 64)
                    .focused($focused)
                if let unit {
                    Text(unit == "answers" && value == 1 ? "answer" : unit)
                        .foregroundStyle(palette.textSecondary)
                }
            }
        }
        .padding(.vertical, AmgiSpacing.xxs)
        .onChange(of: focused) { _, focused in
            if !focused { isBlank = false }
        }
    }

    private var input: Binding<String> {
        Binding {
            isBlank ? "" : String(value)
        } set: { text in
            let digits = text.compactMap { character -> String? in
                guard let digit = character.wholeNumberValue, (0...9).contains(digit) else { return nil }
                return String(digit)
            }.joined()
            isBlank = digits.isEmpty
            guard !digits.isEmpty else { return }
            value = min(range.upperBound, max(range.lowerBound, Int32(digits) ?? range.upperBound))
        }
    }
}

/// Keeps long picker values on a dedicated line so the label can wrap on iPhone.
private struct DeckOptionMenu<Selection: Hashable>: View {
    let title: String
    @Binding var selection: Selection
    let options: [(Selection, String)]
    let fallbackLabel: String
    @Environment(\.palette) private var palette

    init(_ title: String, selection: Binding<Selection>, options: [(Selection, String)], fallbackLabel: String = "—") {
        self.title = title
        self._selection = selection
        self.options = options
        self.fallbackLabel = fallbackLabel
    }

    var body: some View {
        let currentLabel = options.first { $0.0 == selection }?.1 ?? fallbackLabel
        Menu {
            Picker(title, selection: $selection) {
                ForEach(options.map { Option(value: $0.0, label: $0.1) }, id: \.value) { option in
                    Text(option.label).tag(option.value)
                }
            }
            .pickerStyle(.inline)
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: AmgiSpacing.xxs) {
                    Text(title).foregroundStyle(palette.textPrimary)
                    Text(currentLabel).foregroundStyle(palette.textSecondary)
                }
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.up.chevron.down")
                    .amgiFont(.micro)
                    .foregroundStyle(palette.textSecondary)
            }
            .contentShape(Rectangle())
        }
        .accessibilityLabel(Text(title))
        .accessibilityValue(Text(currentLabel))
    }

    private struct Option {
        let value: Selection
        let label: String
    }
}

/// Reused across sections: "<label> ...... <valueText>" with a slider below.
struct LabeledSlider: View {
    let label: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double
    let valueText: String

    @Environment(\.palette) private var palette

    init(label: String, value: Binding<Double>, in range: ClosedRange<Double>, step: Double, valueText: String) {
        self.label = label
        self._value = value
        self.range = range
        self.step = step
        self.valueText = valueText
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(label)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(valueText).foregroundStyle(palette.textSecondary)
            }
            Slider(value: $value, in: range, step: step)
        }
    }
}

private extension FsrsSection {
    /// The desktop's `dynamic-dr-actions` row and its warning.
    @ViewBuilder
    var dynamicDesiredRetentionActions: some View {
        let status = dynamicDesiredRetentionStatus
        let bounds = [status.retentionMin, status.retentionMax]
            .map(DynamicDesiredRetentionPolicy.Status.formatBound)
            .joined(separator: " - ")
        LabeledContent("Weight", value: DynamicDesiredRetentionPlot.formatWeight(status.weight))
        LabeledContent("Bounds", value: bounds)
        Button(action: onOpenDynamicDesiredRetentionPlot) {
            Label("Visualize DR plot", systemImage: "cube")
        }
        .disabled(!status.ready)
        if !status.warning.isEmpty {
            Text(status.warning)
                .amgiFont(.caption)
                .foregroundStyle(palette.warning)
        }
    }

    static let commonMinimumIntervals = [1, 60, 600, 3600, 86_400]

    /// Common choices, plus the preset's value when it is something else.
    static func minimumIntervalOptions(showing current: Int) -> [Int] {
        commonMinimumIntervals.contains(current)
            ? commonMinimumIntervals
            : (commonMinimumIntervals + [current]).sorted()
    }

    /// "1s", "10m", "1h", "2d" — the largest unit that divides evenly,
    /// matching the desktop's minimum-interval field.
    static func formatInterval(_ seconds: Int) -> String {
        let units: [(String, Int)] = [("d", 86_400), ("h", 3600), ("m", 60), ("s", 1)]
        let value = max(1, seconds)
        let (suffix, unit) = units.first { value % $0.1 == 0 } ?? ("s", 1)
        return "\(value / unit)\(suffix)"
    }
}

private extension EasyDaysSection {
    /// Anki stores easyDaysPercentages indexed Mon=0..Sun=6. Use fixed
    /// short labels rather than `Calendar.shortWeekdaySymbols` so the UI
    /// order matches the underlying storage regardless of locale.
    static func weekdayLabel(_ idx: Int) -> String {
        ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"][idx]
    }
}
