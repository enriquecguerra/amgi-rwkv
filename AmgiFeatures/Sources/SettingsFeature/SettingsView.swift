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
            // Icon tiles on this page only, one Monokai hue per section.
            .environment(\.settingsShowsRowIcons, true)
        }
        .amgiPageBackground()
        .navigationTitle("Settings")
    }

    private var dashboardSection: some View {
        Group {
            SettingsSectionHeader(title: "Dashboards")
            SettingsGroup {
                SettingsRowLink(title: "Today", systemImage: "graduationcap", tone: .yellow) {
                    DashboardPreferencesView(forStatistics: false)
                }
                SettingsSeparator()
                SettingsRowLink(title: "Statistics", systemImage: "chart.bar", tone: .yellow) {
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
                    tone: .mature,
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
                    tone: .accent,
                    detail: AccountStore.shared.current.displayName
                ) {
                    AccountsSettingsView(onSwitchProfile: onSwitchProfile)
                }
                SettingsSeparator()
                SettingsRowLink(
                    title: "Sync Server",
                    systemImage: "arrow.triangle.2.circlepath",
                    tone: .accent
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
                    tone: .review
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
                    tone: .learning
                ) {
                    DeckTemplateListView()
                }
                SettingsSeparator()
                SettingsRowLink(
                    title: "Template Overrides",
                    systemImage: "arrow.turn.down.right",
                    tone: .learning
                ) {
                    TemplateOverridesView()
                }
                SettingsSeparator()
                SettingsRowLink(
                    title: "Code Editor",
                    systemImage: "chevron.left.forwardslash.chevron.right",
                    tone: .learning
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
                    tone: .neutral
                ) {
                    TagsView()
                }
                SettingsSeparator()
                SettingsRowLink(
                    title: "Database",
                    systemImage: "internaldrive",
                    tone: .neutral
                ) {
                    MaintenanceView()
                }
                SettingsSeparator()
                SettingsRowLink(
                    title: "Empty Cards",
                    systemImage: "square.dashed",
                    tone: .neutral
                ) {
                    EmptyCardsView()
                }
                SettingsSeparator()
                SettingsRowLink(
                    title: "Backups",
                    systemImage: "clock.arrow.circlepath",
                    tone: .neutral
                ) {
                    BackupView(username: AccountStore.shared.current.displayName)
                }
                SettingsSeparator()
                SettingsRowLink(
                    title: "Media Check",
                    systemImage: "photo",
                    tone: .neutral
                ) {
                    MediaCheckResultView()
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
                    tone: .neutral,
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

    var body: some View {
        Form {
            if forStatistics {
                Picker("Default period", selection: $defaultPeriod) {
                    Text("Resume Last Used").tag(StudyPresentationPreferences.resumeLastPeriod)
                    ForEach(StatsPeriod.allCases, id: \.rawValue) { period in
                        Text(period.rawValue).tag(period.rawValue)
                    }
                }
            } else {
                Picker("Due summary", selection: $todayLayout) {
                    Text("Ring").tag(StudyPresentationPreferences.TodayLayout.ring)
                    Text("Card").tag(StudyPresentationPreferences.TodayLayout.card)
                }
                Picker("Due count", selection: $todayCount) {
                    Text("Filtered").tag(StudyPresentationPreferences.TodayCount.filtered)
                    Text("Unfiltered").tag(StudyPresentationPreferences.TodayCount.unfiltered)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .amgiPageBackground()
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
