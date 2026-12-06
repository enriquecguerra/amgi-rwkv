//
//  ReviewSettingsView.swift
//  SettingsFeature
//
//  Created by Vladimir Gusev on 02.05.2026.
//

package import SwiftUI
import AppCore
import Theme
import Sharing
import ReviewCore
import ReviewFeature
import AnkiBackend
import AnkiClients
import AnkiKit
import AnkiServices
import AppShared
import Dependencies

package struct ReviewSettingsView: View {
    package init() {}
    @Shared(.appStorage(ReviewPreferences.Keys.openLinksExternally))
    private var openLinksExternally: Bool = true

    @Shared(.appStorage(ReviewPreferences.Keys.hideReviewerBars))
    private var hideReviewerBars: Bool = false


    @Shared(.appStorage(ReviewPreferences.Keys.hideTopReviewerBar))
    private var hideTopReviewerBar: Bool = false

    @Shared(.appStorage(ReviewPreferences.Keys.hideBottomReviewerBar))
    private var hideBottomReviewerBar: Bool = false

    @Shared(.appStorage(ReviewPreferences.Keys.matchBothReviewerBars))
    private var matchBothReviewerBars = false

    @Shared(.appStorage(ReviewPreferences.Keys.matchTopReviewerBar))
    private var matchTopReviewerBar = false

    @Shared(.appStorage(ReviewPreferences.Keys.matchBottomReviewerBar))
    private var matchBottomReviewerBar = false

    @Shared(.appStorage(ReviewPreferences.Keys.hideReviewerTopControls))
    private var hideReviewerTopControls = false

    @Shared(.appStorage(ReviewPreferences.Keys.hideReviewStatusBar))
    private var hideReviewStatusBar = false

    @Shared(.appStorage(ReviewPreferences.Keys.showRevealButton))
    private var showRevealButton = false

    @Shared(.appStorage(ReviewPreferences.Keys.showRemainingDays))
    private var showRemainingDays: Bool = true

    @Shared(.appStorage(ReviewPreferences.Keys.showNextReviewTime))
    private var showNextReviewTime: Bool = true

    @Shared(.appStorage(ReviewPreferences.Keys.showCorrectnessSymbols))
    private var showFeedbackTicks = true

    @Shared(.appStorage(ReviewPreferences.Keys.playAudioInSilentMode))
    private var playAudioInSilentMode: Bool = false

    @Shared(.appStorage(RwkvEnvironment.precisionKey))
    private var rwkvStatePrecision: String = RwkvEnvironment.defaultPrecision

    @Dependency(\.rwkvClient) private var rwkv
    @Dependency(\.collectionStore) private var store
    @Dependency(\.ankiBackend) private var backend
    /// Synced with the collection, like the desktop's preference.
    @State private var showFuzzDelta = false
    @State private var confirmRescheduleAll = false
    @State private var rescheduling = false
    @State private var rescheduleMessage: String?

    package var body: some View {
        SettingsPage {
            VStack(alignment: .leading, spacing: 0) {
                reviewerBarsSection
                barColorsSection
                answerButtonsSection
                linksAndAudioSection
                if rwkv.isAvailable() {
                    rwkvSection
                }
            }
            .frame(maxWidth: 630)
            .frame(maxWidth: .infinity)
        }
        .navigationTitle("Review")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            let stored: Bool? = try? backend.getConfigJSONValue(for: fuzzDeltaConfigKey)
            showFuzzDelta = stored ?? false
        }
    }

    private var reviewerBarsSection: some View {
        Group {
            SettingsSectionHeader(title: "Reviewer Bars")
            SettingsGroup {
                SettingsToggleRow(
                    title: "Hide all reviewer bars",
                    systemImage: "rectangle.expand.vertical",
                    tone: .accent,
                    isOn: Binding($hideReviewerBars)
                )
                SettingsSeparator()
                SettingsToggleRow(
                    title: "Hide top bar",
                    systemImage: "menubar.rectangle",
                    tone: .mature,
                    isOn: Binding($hideTopReviewerBar)
                )
                .disabled(hideReviewerBars)
                SettingsSeparator()
                SettingsToggleRow(
                    title: "Hide top controls",
                    systemImage: "ellipsis.circle",
                    tone: .accent,
                    isOn: Binding($hideReviewerTopControls)
                )
                .disabled(hideReviewerBars || hideTopReviewerBar)
                SettingsSeparator()
                SettingsToggleRow(
                    title: "Hide bottom bar",
                    systemImage: "dock.rectangle",
                    tone: .mature,
                    isOn: Binding($hideBottomReviewerBar)
                )
                .disabled(hideReviewerBars)
                SettingsSeparator()
                SettingsToggleRow(
                    title: "Hide status bar during review",
                    systemImage: "iphone",
                    tone: .info,
                    isOn: Binding($hideReviewStatusBar)
                )
            }
            if hideReviewerBars || hideTopReviewerBar {
                SettingsFootnote("Top controls are already hidden with the top bar.")
            }
        }
    }

    private var barColorsSection: some View {
        Group {
            SettingsSectionHeader(title: "Bar Colors")
            SettingsGroup {
                SettingsToggleRow(
                    title: "Match both bars to card",
                    systemImage: "paintbrush.fill",
                    tone: .mature,
                    isOn: Binding($matchBothReviewerBars)
                )
                SettingsSeparator()
                SettingsToggleRow(
                    title: "Match top bar to card",
                    systemImage: "rectangle.topthird.inset.filled",
                    tone: .mature,
                    isOn: Binding(
                        get: { matchBothReviewerBars || matchTopReviewerBar },
                        set: { matchTopReviewerBar = $0 }
                    )
                )
                .disabled(matchBothReviewerBars)
                SettingsSeparator()
                SettingsToggleRow(
                    title: "Match bottom bar to card",
                    systemImage: "rectangle.bottomthird.inset.filled",
                    tone: .mature,
                    isOn: Binding(
                        get: { matchBothReviewerBars || matchBottomReviewerBar },
                        set: { matchBottomReviewerBar = $0 }
                    )
                )
                .disabled(matchBothReviewerBars)
            }
            if matchBothReviewerBars {
                SettingsFootnote("Turn off Match both bars to card to set each bar separately.")
            }
        }
    }

    private var answerButtonsSection: some View {
        Group {
            SettingsSectionHeader(title: "Answer & Feedback")
            SettingsGroup {
                SettingsToggleRow(
                    title: "Show Answer button",
                    systemImage: "rectangle.bottomthird.inset.filled",
                    tone: .accent,
                    isOn: Binding($showRevealButton)
                )
                SettingsSeparator()
                SettingsToggleRow(
                    title: "Hide counts",
                    systemImage: "number",
                    tone: .review,
                    isOn: Binding(
                        get: { !showRemainingDays },
                        set: { showRemainingDays = !$0 }
                    )
                )
                SettingsSeparator()
                SettingsToggleRow(
                    title: "Show next review time",
                    systemImage: "clock",
                    tone: .info,
                    isOn: Binding($showNextReviewTime)
                )
                SettingsSeparator()
                SettingsToggleRow(
                    title: "Show fuzz delta beside intervals",
                    systemImage: "plusminus",
                    tone: .review,
                    isOn: Binding(
                        get: { showFuzzDelta },
                        set: { newValue in
                            showFuzzDelta = newValue
                            try? backend.setConfigJSONValue(newValue, for: fuzzDeltaConfigKey)
                        }
                    )
                )
                SettingsSeparator()
                SettingsToggleRow(
                    title: "Feedback ticks",
                    systemImage: "checkmark.circle",
                    tone: .mature,
                    isOn: Binding($showFeedbackTicks)
                )
            }
        }
    }

    private var linksAndAudioSection: some View {
        Group {
            SettingsSectionHeader(title: "Links & Audio")
            SettingsGroup {
                SettingsToggleRow(
                    title: "Open links externally",
                    systemImage: "arrow.up.right.square",
                    tone: .accent,
                    isOn: Binding($openLinksExternally)
                )
                SettingsSeparator()
                SettingsToggleRow(
                    title: "Play audio in silent mode",
                    systemImage: "speaker.wave.2",
                    tone: .learning,
                    isOn: Binding($playAudioInSilentMode)
                )
            }
        }
    }

    private var rwkvSection: some View {
        Group {
            SettingsSectionHeader(title: "RWKV State")
            SettingsGroup {
                SettingsMenuRow(
                    title: "Storage precision",
                    systemImage: "cpu",
                    tone: .info,
                    selection: Binding(
                        get: { RwkvEnvironment.effectivePrecision(rwkvStatePrecision) },
                        set: { rwkvStatePrecision = $0 }
                    ),
                    choices: [RwkvEnvironment.defaultPrecision, "compact_cards_int4", "int8", "f32"],
                    optionTitle: { precision in
                        switch precision {
                        case RwkvEnvironment.defaultPrecision: "Compact low-rank"
                        case "compact_cards_int4": "Compact int4 cards"
                        default: precision
                        }
                    }
                )
            }
            Text("Compact low-rank matches the Windows default for the Small models. Storage precision affects memory, disk use, and predictions. Changing it rebuilds the local model state from review history.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.leading)
                .lineSpacing(2)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, AmgiSpacing.md)
                .padding(.horizontal, AmgiSpacing.lg * 2)
            SettingsSectionHeader(title: "RWKV Maintenance")
            SettingsGroup {
                SettingsButtonRow(
                    title: "Reschedule All Decks with RWKV-Curve",
                    systemImage: "brain",
                    tone: .accent,
                    isBusy: rescheduling
                ) {
                    confirmRescheduleAll = true
                }
                .disabled(rescheduling)
            }
            SettingsFootnote("This updates due dates for review cards in RWKV-Curve presets.")
        }
        .alert("Reschedule all decks with RWKV-Curve?", isPresented: $confirmRescheduleAll) {
            Button("Reschedule") {
                Task { await rescheduleAll() }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Review cards whose preset uses RWKV-Curve get RWKV's current interval and stability. No review history is added.")
        }
        .alert(
            "RWKV Reschedule",
            isPresented: Binding(
                get: { rescheduleMessage != nil },
                set: { if !$0 { rescheduleMessage = nil } }
            )
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(rescheduleMessage ?? "")
        }
    }

    private func rescheduleAll() async {
        rescheduling = true
        defer { rescheduling = false }
        do {
            let result = try await rwkv.reschedule(nil)
            if !result.built {
                rescheduleMessage = "RWKV reschedule could not be started."
            } else if result.predicted == 0 {
                rescheduleMessage = "No review cards use RWKV-Curve."
            } else {
                rescheduleMessage = "RWKV rescheduled \(result.updated) cards."
                store.apply(CollectionChanges(card: true, deck: true, studyQueues: true))
            }
        } catch {
            rescheduleMessage = "RWKV reschedule failed: \(error.localizedDescription)"
        }
    }

}

#if DEBUG

#Preview {
    NavigationStack {
        ReviewSettingsView()
    }
}
#endif
