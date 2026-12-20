//
//  SettingsView.swift
//  SettingsFeature
//
//  Created by Vladimir Gusev on 28.04.2026.
//

package import SwiftUI
import Theme
package import AppCore
import AppShared
import BrowseFeature
import StatsCharts
import TemplatesFeature

/// Settings, following the `amgi-settings.jsx` screen in the Amgi design
/// project: native large-title navigation bar, grouped inset panels, tinted glyph
/// tiles, and trailing values.
///
/// Row inventory is the app's real screens rather than the mock's — the
/// mock names four destinations that don't exist (Privacy & Data, a global
/// FSRS Scheduler, an auto-card-from-highlights toggle, onboarding replay)
/// and omits three that do (Backups, Media Check, Code Editor).
package struct SettingsView: View {
    private let onSwitchProfile: (AmgiAccount) async -> Void

    /// - Parameter onSwitchProfile: profile switching closes/reopens the
    ///   collection, cancels sync and flips the keychain anchor — composition-
    ///   root work that lives in `RootFeature/ProfileSwitching.swift`.
    package init(onSwitchProfile: @escaping (AmgiAccount) async -> Void) {
        self.onSwitchProfile = onSwitchProfile
    }


    package var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                appearanceSection
                accountSection
                studySection
                templatesSection
                dashboardSection
                maintenanceSection
                aboutSection
            }
            .padding(.bottom, AmgiSpacing.xl)
        }
        .amgiPageBackground()
        .navigationTitle("Settings")
    }

    private var dashboardSection: some View {
        Group {
            SettingsSectionHeader(title: "Dashboards")
            SettingsGroup {
                SettingsRowLink(title: "Today", systemImage: "graduationcap", tone: .progress) {
                    DashboardPreferencesView(forStatistics: false)
                }
                SettingsSeparator()
                SettingsRowLink(title: "Statistics", systemImage: "chart.bar", tone: .progress) {
                    DashboardPreferencesView(forStatistics: true)
                }
            }
        }
    }

    // MARK: - Sections

    private var appearanceSection: some View {
        Group {
            SettingsSectionHeader(title: "Appearance")
            SettingsGroup {
                SettingsRowLink(
                    title: "Theme & Appearance",
                    systemImage: "paintpalette",
                    tone: .appearance,
                    detail: themeName
                ) {
                    AppearanceSettingsView(manager: .shared)
                }
            }
        }
    }

    private var accountSection: some View {
        Group {
            SettingsSectionHeader(title: "Account")
            SettingsGroup {
                SettingsRowLink(
                    title: "Profiles",
                    systemImage: "person.crop.circle",
                    tone: .account,
                    detail: AccountStore.shared.current.displayName
                ) {
                    AccountsSettingsView(onSwitchProfile: onSwitchProfile)
                }
                SettingsSeparator()
                SettingsRowLink(
                    title: "Sync Server",
                    systemImage: "arrow.triangle.2.circlepath",
                    tone: .account
                ) {
                    SyncSettingsView()
                }
            }
        }
    }

    private var studySection: some View {
        Group {
            SettingsSectionHeader(title: "Study")
            SettingsGroup {
                SettingsRowLink(
                    title: "Review Behavior",
                    systemImage: "timer",
                    tone: .study
                ) {
                    ReviewSettingsView()
                }
            }
        }
    }

    private var templatesSection: some View {
        Group {
            SettingsSectionHeader(title: "Card Templates")
            SettingsGroup {
                SettingsRowLink(
                    title: "Manage Templates",
                    systemImage: "doc.text",
                    tone: .content
                ) {
                    DeckTemplateListView()
                }
                SettingsSeparator()
                SettingsRowLink(
                    title: "Template Overrides",
                    systemImage: "arrow.turn.down.right",
                    tone: .content
                ) {
                    TemplateOverridesView()
                }
                SettingsSeparator()
                SettingsRowLink(
                    title: "Code Editor",
                    systemImage: "chevron.left.forwardslash.chevron.right",
                    tone: .content
                ) {
                    CodeEditorSettingsView()
                }
            }
        }
    }

    private var maintenanceSection: some View {
        Group {
            SettingsSectionHeader(title: "Maintenance")
            SettingsGroup {
                SettingsRowLink(
                    title: "Manage Tags",
                    systemImage: "tag",
                    tone: .content
                ) {
                    TagsView()
                }
                SettingsSeparator()
                SettingsRowLink(
                    title: "Media Check",
                    systemImage: "photo",
                    tone: .content
                ) {
                    MediaCheckResultView()
                }
                SettingsSeparator()
                SettingsRowLink(
                    title: "Database",
                    systemImage: "internaldrive",
                    tone: .system
                ) {
                    MaintenanceView()
                }
                SettingsSeparator()
                SettingsRowLink(
                    title: "Empty Cards",
                    systemImage: "square.dashed",
                    tone: .system
                ) {
                    EmptyCardsView()
                }
                SettingsSeparator()
                SettingsRowLink(
                    title: "Backups",
                    systemImage: "clock.arrow.circlepath",
                    tone: .system
                ) {
                    BackupView(username: AccountStore.shared.current.displayName)
                }
            }
        }
    }

    private var aboutSection: some View {
        Group {
            SettingsSectionHeader(title: "About")
            SettingsGroup {
                SettingsRowLink(
                    title: "About Amgi RWKV",
                    systemImage: "info.circle",
                    tone: .system,
                    detail: appVersion
                ) {
                    AboutView()
                }
            }
        }
    }

    // MARK: - Trailing values

    private var themeName: String {
        let id = ThemeManager.shared.themeID.rawValue
        return ThemeRegistry.shared.allThemes()
            .first { $0.id == id }?
            .displayName ?? "—"
    }

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "—"
    }
}

private struct DashboardPreferencesView: View {
    let forStatistics: Bool

    @AppStorage(StudyPresentationPreferences.todayLayoutKey)
    private var todayLayout = StudyPresentationPreferences.TodayLayout.ring
    @AppStorage(StudyPresentationPreferences.todayCountKey)
    private var todayCount = StudyPresentationPreferences.TodayCount.filtered
    @AppStorage(StudyPresentationPreferences.statsDefaultPeriodKey)
    private var defaultPeriod = StudyPresentationPreferences.resumeLastPeriod

    @AppStorage(FocusAnimationPreferences.breatheKey) private var focusBreathe = true
    @AppStorage(FocusAnimationPreferences.orbitKey) private var focusOrbit = true
    @AppStorage(FocusAnimationPreferences.swayKey) private var focusSway = true
    @AppStorage(FocusAnimationPreferences.shineKey) private var focusShine = true
    @AppStorage(FocusAnimationPreferences.sparklesKey) private var focusSparkles = true
    @AppStorage(FocusAnimationPreferences.spinKey) private var focusSpin = false
    @AppStorage(FocusAnimationPreferences.stretchKey) private var focusStretch = false

    var body: some View {
        // The same custom groups and icon rows as the other Settings pages, so
        // this page also sits on the theme surface.
        SettingsPage {
            SettingsGroup {
                if forStatistics {
                    SettingsPickerRow(
                        title: "Default period",
                        systemImage: "calendar",
                        tone: .progress,
                        selection: $defaultPeriod
                    ) {
                        Text("Resume Last Used").tag(StudyPresentationPreferences.resumeLastPeriod)
                        ForEach(StatsPeriod.allCases, id: \.rawValue) { period in
                            Text(period.rawValue).tag(period.rawValue)
                        }
                    }
                } else {
                    SettingsPickerRow(
                        title: "Due summary",
                        systemImage: "circle.circle",
                        tone: .progress,
                        selection: $todayLayout
                    ) {
                        Text("Ring").tag(StudyPresentationPreferences.TodayLayout.ring)
                        Text("Card").tag(StudyPresentationPreferences.TodayLayout.card)
                        Text("Focus").tag(StudyPresentationPreferences.TodayLayout.focus)
                    }
                    // Focus shows no count, so there is nothing to choose.
                    if todayLayout != .focus {
                        SettingsSeparator()
                        SettingsPickerRow(
                            title: "Due count",
                            systemImage: "number",
                            tone: .progress,
                            selection: $todayCount
                        ) {
                            Text("Filtered").tag(StudyPresentationPreferences.TodayCount.filtered)
                            Text("Unfiltered").tag(StudyPresentationPreferences.TodayCount.unfiltered)
                        }
                    }
                }
            }
            .padding(.top, AmgiSpacing.lg)

            if !forStatistics && todayLayout == .focus {
                SettingsSectionHeader(title: "Focus Animations")
                SettingsGroup {
                    SettingsToggleRow(
                        title: "Breathing glow",
                        systemImage: "sun.max",
                        tone: .appearance,
                        isOn: $focusBreathe
                    )
                    SettingsSeparator()
                    SettingsToggleRow(
                        title: "Orbit light",
                        systemImage: "circle.dotted",
                        tone: .appearance,
                        isOn: $focusOrbit
                    )
                    SettingsSeparator()
                    SettingsToggleRow(
                        title: "Ring sway",
                        systemImage: "gyroscope",
                        tone: .appearance,
                        isOn: $focusSway
                    )
                    SettingsSeparator()
                    SettingsToggleRow(
                        title: "Star shine",
                        systemImage: "sparkle",
                        tone: .appearance,
                        isOn: $focusShine
                    )
                    SettingsSeparator()
                    SettingsToggleRow(
                        title: "Sparkles and shooting stars",
                        systemImage: "sparkles",
                        tone: .appearance,
                        isOn: $focusSparkles
                    )
                    SettingsSeparator()
                    SettingsToggleRow(
                        title: "Star spin",
                        systemImage: "arrow.trianglehead.2.clockwise",
                        tone: .appearance,
                        isOn: $focusSpin
                    )
                    SettingsSeparator()
                    SettingsToggleRow(
                        title: "Stretchy points",
                        systemImage: "hand.draw",
                        tone: .appearance,
                        isOn: $focusStretch
                    )
                }
            }
        }
        .navigationTitle(forStatistics ? "Statistics" : "Today")
    }
}

#if DEBUG

#Preview {
    NavigationStack {
        SettingsView(onSwitchProfile: { _ in })
    }
}
#endif
