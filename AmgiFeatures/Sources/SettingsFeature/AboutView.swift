//
//  AboutView.swift
//  SettingsFeature
//
//  Created by Vladimir Gusev on 28.04.2026.
//

import SwiftUI
import Theme

struct AboutView: View {
    @Environment(\.palette) private var palette

    private var appVersion: String {
        let bundle = Bundle.main
        let short = bundle.infoDictionary?["CFBundleShortVersionString"] as? String ?? "—"
        let build = bundle.infoDictionary?["CFBundleVersion"] as? String ?? "—"
        return "\(short) (\(build))"
    }

    var body: some View {
        SettingsPage {
            SettingsSectionHeader(title: "Amgi RWKV")
            SettingsGroup {
                SettingsValueRow(
                    title: "Version",
                    value: appVersion,
                    systemImage: "number",
                    tone: .system
                )
            }

            creditsSection
        }
        .navigationTitle("About")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var creditsSection: some View {
        Group {
            SettingsSectionHeader(title: "Source & Credits")
            SettingsGroup {
                creditLink("Amgi RWKV fork", repo: "enriquecguerra/amgi-rwkv", icon: "arrow.triangle.branch")
                SettingsSeparator()
                creditLink("Ivan Melck’s FSRS-7 / RWKV fork", repo: "Ivan-Melck/amgi-fsrs7-rwkv", icon: "arrow.triangle.branch")
                SettingsSeparator()
                creditLink("Original Amgi by Vladimir Gusev", repo: "antigluten/amgi", icon: "iphone")
                SettingsSeparator()
                creditLink("DreamAfar’s Amgi fork", repo: "DreamAfar/Amgi", icon: "arrow.triangle.branch")
                SettingsSeparator()
                creditLink("Original Anki engine", repo: "ankitects/anki", icon: "shippingbox")
                SettingsSeparator()
                creditLink("Anki engine fork", repo: "JSchoreels/anki", icon: "arrow.triangle.branch")
                SettingsSeparator()
                creditLink("RWKV models", repo: "JSchoreels/anki-rwkv", icon: "brain")
                SettingsSeparator()
                creditLink("FSRS scheduling models", repo: "open-spaced-repetition/free-spaced-repetition-scheduler", icon: "chart.line.uptrend.xyaxis")
                SettingsSeparator()
                creditLink(
                    "Anki engine license",
                    value: "AGPL-3.0",
                    address: "https://www.gnu.org/licenses/agpl-3.0.html",
                    icon: "doc.text"
                )
                SettingsSeparator()
                creditLink(
                    "Support Anki",
                    value: "AnkiMobile on the App Store",
                    address: "https://apps.apple.com/app/id373493387",
                    icon: "heart"
                )
            }
            SettingsFootnote("Amgi RWKV is a personal fork of Ivan Melck’s FSRS-7 / RWKV fork of Vladimir Gusev’s Amgi. DreamAfar’s Amgi fork contributed features including image occlusion and template editing.")
            SettingsFootnote("The app uses JSchoreels’ fork of the Anki Rust engine, originally developed by the Anki project.")
        }
    }

    private func creditLink(_ title: String, repo: String, icon: String) -> some View {
        creditLink(title, value: repo, address: "https://github.com/\(repo)", icon: icon)
    }

    @ViewBuilder
    private func creditLink(_ title: String, value: String, address: String, icon: String) -> some View {
        if let url = URL(string: address) {
            Link(destination: url) {
                HStack(spacing: AmgiSpacing.md) {
                    SettingsIconTile(systemImage: icon, tone: .system)
                    VStack(alignment: .leading, spacing: AmgiSpacing.xxs) {
                        Text(title)
                            .amgiFont(.body)
                            .foregroundStyle(palette.textPrimary)
                        Text(value)
                            .amgiFont(.caption)
                            .foregroundStyle(palette.link)
                    }
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)

                    Image(systemName: "arrow.up.right")
                        .amgiFont(.caption)
                        .foregroundStyle(palette.textTertiary)
                        .accessibilityHidden(true)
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

#if DEBUG

// MARK: - Preview

#Preview {
    NavigationStack { AboutView() }
}
#endif
