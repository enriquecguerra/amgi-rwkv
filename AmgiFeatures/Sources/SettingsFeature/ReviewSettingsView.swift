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

    @Shared(.appStorage(ReviewPreferences.Keys.tapToShowRatingBar))
    private var tapToShowRatingBar: Bool = true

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

    @Shared(.appStorage(ReviewPreferences.Keys.cardAppearanceStartMode))
    private var cardAppearanceStartModeRaw: String = CardAppearanceStartMode.cardDefault.rawValue

    @Shared(.appStorage(ReviewPreferences.Keys.cardAppearanceDefaultOLED))
    private var cardAppearanceDefaultOLED: Bool = false

    @Shared(.appStorage(ReviewPreferences.Keys.cardAppearanceDefaultCompact))
    private var cardAppearanceDefaultCompact: Bool = false

    @Shared(.appStorage(ReviewPreferences.Keys.cardAppearanceOLED))
    private var cardAppearanceOLED: Bool = false

    @Shared(.appStorage(ReviewPreferences.Keys.cardAppearanceCompact))
    private var cardAppearanceCompact: Bool = false

    @Shared(.appStorage(ReviewPreferences.Keys.cardAppearanceDeckPresets))
    private var cardAppearanceDeckPresetsRaw: String = "{}"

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
                cardAppearanceSection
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

    private var cardAppearanceStartMode: CardAppearanceStartMode {
        CardAppearanceStartMode(rawValue: cardAppearanceStartModeRaw) ?? .cardDefault
    }

    private var cardAppearanceSection: some View {
        let mode = cardAppearanceStartMode
        let presetCount = CardAppearancePresets.decode(cardAppearanceDeckPresetsRaw).count
        return Group {
            SettingsSectionHeader(title: "Card Appearance")
            SettingsGroup {
                SettingsMenuRow(
                    title: "Session behavior",
                    systemImage: "sparkles",
                    tone: .study,
                    selection: Binding(
                        get: { mode },
                        set: { newMode in
                            $cardAppearanceStartModeRaw.withLock { $0 = newMode.rawValue }
                        }
                    ),
                    choices: CardAppearanceStartMode.allCases,
                    optionTitle: { $0.displayName }
                )
                if mode != .cardDefault {
                    SettingsSeparator()
                    SettingsToggleRow(
                        title: "OLED black background",
                        systemImage: "circle.lefthalf.filled",
                        tone: .appearance,
                        isOn: Binding(
                            get: { mode == .rememberLast ? cardAppearanceOLED : cardAppearanceDefaultOLED },
                            set: { value in
                                $cardAppearanceDefaultOLED.withLock { $0 = value }
                                if mode == .rememberLast {
                                    $cardAppearanceOLED.withLock { $0 = value }
                                }
                            }
                        )
                    )
                    SettingsSeparator()
                    SettingsToggleRow(
                        title: "Compact extra field",
                        systemImage: "rectangle.compress.vertical",
                        tone: .appearance,
                        isOn: Binding(
                            get: { mode == .rememberLast ? cardAppearanceCompact : cardAppearanceDefaultCompact },
                            set: { value in
                                $cardAppearanceDefaultCompact.withLock { $0 = value }
                                if mode == .rememberLast {
                                    $cardAppearanceCompact.withLock { $0 = value }
                                }
                            }
                        )
                    )
                }
                SettingsSeparator()
                SettingsRowLink(
                    title: "Deck presets",
                    systemImage: "folder",
                    tone: .appearance,
                    detail: presetCount == 0 ? "None" : "\(presetCount)"
                ) {
                    CardAppearanceDeckPresetsView()
                }
            }
            SettingsFootnote(cardAppearanceFootnote(for: mode))
        }
    }

    private func cardAppearanceFootnote(for mode: CardAppearanceStartMode) -> String {
        switch mode {
        case .cardDefault:
            return "Starts from each card template's default and resets after every review session. Deck presets override this for a deck and its subdecks."
        case .rememberLast:
            return "Carries over your last OLED and Compact toggles across review sessions and app launches. Deck presets override this for a deck and its subdecks."
        case .alwaysCustom:
            return "Starts every review session with the OLED and Compact defaults above, regardless of temporary toggles during review. Deck presets override this for a deck and its subdecks."
        }
    }

    private var reviewerBarsSection: some View {
        Group {
            SettingsSectionHeader(title: "Reviewer Bars")
            SettingsGroup {
                SettingsToggleRow(
                    title: "Hide all reviewer bars",
                    systemImage: "rectangle.expand.vertical",
                    tone: .appearance,
                    isOn: Binding($hideReviewerBars)
                )
                SettingsSeparator()
                SettingsToggleRow(
                    title: "Hide top bar",
                    systemImage: "menubar.rectangle",
                    tone: .appearance,
                    isOn: Binding($hideTopReviewerBar)
                )
                .disabled(hideReviewerBars)
                SettingsSeparator()
                SettingsToggleRow(
                    title: "Hide top controls",
                    systemImage: "ellipsis.circle",
                    tone: .appearance,
                    isOn: Binding($hideReviewerTopControls)
                )
                .disabled(hideReviewerBars || hideTopReviewerBar)
                SettingsSeparator()
                SettingsToggleRow(
                    title: "Hide bottom bar",
                    systemImage: "dock.rectangle",
                    tone: .appearance,
                    isOn: Binding($hideBottomReviewerBar)
                )
                .disabled(hideReviewerBars)
                if hideReviewerBars || hideBottomReviewerBar {
                    SettingsSeparator()
                    SettingsToggleRow(
                        title: "Tap bottom center to show grades",
                        systemImage: "hand.tap",
                        tone: .study,
                        isOn: Binding($tapToShowRatingBar)
                    )
                }
                SettingsSeparator()
                SettingsToggleRow(
                    title: "Hide status bar during review",
                    systemImage: "iphone",
                    tone: .appearance,
                    isOn: Binding($hideReviewStatusBar)
                )
            }
            if hideReviewerBars || hideTopReviewerBar {
                SettingsFootnote("Top controls are already hidden with the top bar.")
            }
            if (hideReviewerBars || hideBottomReviewerBar) && tapToShowRatingBar {
                SettingsFootnote("After the answer shows, tap the bottom center of the card to bring up the grade buttons. They fade out after a few seconds, or as soon as you grade.")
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
                    tone: .appearance,
                    isOn: Binding($matchBothReviewerBars)
                )
                SettingsSeparator()
                SettingsToggleRow(
                    title: "Match top bar to card",
                    systemImage: "rectangle.topthird.inset.filled",
                    tone: .appearance,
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
                    tone: .appearance,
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
                    tone: .study,
                    isOn: Binding($showRevealButton)
                )
                SettingsSeparator()
                SettingsToggleRow(
                    title: "Hide counts",
                    systemImage: "number",
                    tone: .progress,
                    isOn: Binding(
                        get: { !showRemainingDays },
                        set: { showRemainingDays = !$0 }
                    )
                )
                SettingsSeparator()
                SettingsToggleRow(
                    title: "Show next review time",
                    systemImage: "clock",
                    tone: .progress,
                    isOn: Binding($showNextReviewTime)
                )
                SettingsSeparator()
                SettingsToggleRow(
                    title: "Show fuzz delta beside intervals",
                    systemImage: "plusminus",
                    tone: .progress,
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
                    tone: .progress,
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
                    tone: .account,
                    isOn: Binding($openLinksExternally)
                )
                SettingsSeparator()
                SettingsToggleRow(
                    title: "Play audio in silent mode",
                    systemImage: "speaker.wave.2",
                    tone: .content,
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
                    tone: .study,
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
            SettingsFootnote("Compact low-rank matches the Windows default for the Small models. Storage precision affects memory, disk use, and predictions. Changing it rebuilds the local model state from review history.")
            SettingsSectionHeader(title: "RWKV Maintenance")
            SettingsGroup {
                SettingsButtonRow(
                    title: "Reschedule All Decks with RWKV-Curve",
                    systemImage: "brain",
                    tone: .study,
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

private struct CardAppearanceDeckPresetsView: View {
    @Shared(.appStorage(ReviewPreferences.Keys.cardAppearanceDeckPresets))
    private var presetsRaw: String = "{}"

    @Dependency(\.deckClient) private var deckClient
    @Environment(\.palette) private var palette
    @State private var decks: [DeckInfo] = []

    private var presets: [String: CardAppearanceDeckPreset] {
        CardAppearancePresets.decode(presetsRaw)
    }

    private var sortedPresetKeys: [String] {
        presets.keys.sorted()
    }

    private var availableDecksToAdd: [DeckInfo] {
        let existing = Set(presets.keys)
        return decks.filter { !existing.contains($0.name) }
    }

    var body: some View {
        SettingsPage {
            VStack(alignment: .leading, spacing: 0) {
                if !availableDecksToAdd.isEmpty {
                    SettingsSectionHeader(title: "Add Deck Preset")
                    SettingsGroup {
                        Menu {
                            ForEach(availableDecksToAdd) { deck in
                                Button(deck.name) {
                                    addPreset(for: deck.name)
                                }
                            }
                        } label: {
                            HStack(spacing: AmgiSpacing.md) {
                                SettingsIconTile(systemImage: "plus", tone: .appearance)
                                Text("Choose a deck…")
                                    .amgiFont(.body)
                                    .foregroundStyle(palette.textPrimary)
                                Spacer(minLength: AmgiSpacing.sm)
                                Image(systemName: "chevron.up.chevron.down")
                                    .amgiFont(.micro)
                                    .foregroundStyle(palette.textTertiary)
                            }
                            .padding(.horizontal, AmgiSpacing.lg)
                            .padding(.vertical, AmgiSpacing.md)
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                    SettingsFootnote("A preset on a parent deck also applies to its subdecks unless a subdeck defines its own preset.")
                }

                if sortedPresetKeys.isEmpty {
                    SettingsSectionHeader(title: "Active Presets")
                    SettingsGroup {
                        Text("No deck presets yet. Add a deck above to pin OLED or Compact behavior for that deck.")
                            .amgiFont(.caption)
                            .foregroundStyle(palette.textSecondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, AmgiSpacing.lg)
                            .padding(.vertical, AmgiSpacing.md)
                    }
                } else {
                    ForEach(sortedPresetKeys, id: \.self) { deckName in
                        if let preset = presets[deckName] {
                            SettingsSectionHeader(title: deckName)
                            SettingsGroup {
                                SettingsToggleRow(
                                    title: "OLED black background",
                                    systemImage: "circle.lefthalf.filled",
                                    tone: .appearance,
                                    isOn: Binding(
                                        get: { preset.oled },
                                        set: { updatePreset(for: deckName, oled: $0, compact: preset.compact) }
                                    )
                                )
                                SettingsSeparator()
                                SettingsToggleRow(
                                    title: "Compact extra field",
                                    systemImage: "rectangle.compress.vertical",
                                    tone: .appearance,
                                    isOn: Binding(
                                        get: { preset.compact },
                                        set: { updatePreset(for: deckName, oled: preset.oled, compact: $0) }
                                    )
                                )
                                SettingsSeparator()
                                Button(role: .destructive) {
                                    removePreset(for: deckName)
                                } label: {
                                    HStack(spacing: AmgiSpacing.md) {
                                        SettingsIconTile(systemImage: "trash", tone: .destructive)
                                        Text("Remove preset")
                                            .amgiFont(.body)
                                            .foregroundStyle(palette.danger)
                                        Spacer(minLength: AmgiSpacing.sm)
                                    }
                                    .padding(.horizontal, AmgiSpacing.lg)
                                    .padding(.vertical, AmgiSpacing.md)
                                    .frame(minHeight: 44)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
            .frame(maxWidth: 630)
            .frame(maxWidth: .infinity)
        }
        .navigationTitle("Deck Presets")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            decks = (try? await deckClient.fetchAll()) ?? []
        }
    }

    private func addPreset(for deckName: String) {
        var next = presets
        next[deckName] = CardAppearanceDeckPreset(oled: true, compact: true)
        $presetsRaw.withLock { $0 = CardAppearancePresets.encode(next) }
    }

    private func updatePreset(for deckName: String, oled: Bool, compact: Bool) {
        var next = presets
        next[deckName] = CardAppearanceDeckPreset(oled: oled, compact: compact)
        $presetsRaw.withLock { $0 = CardAppearancePresets.encode(next) }
    }

    private func removePreset(for deckName: String) {
        var next = presets
        next.removeValue(forKey: deckName)
        $presetsRaw.withLock { $0 = CardAppearancePresets.encode(next) }
    }
}

#if DEBUG

#Preview {
    NavigationStack {
        ReviewSettingsView()
    }
}
#endif
