//
//  AboutView.swift
//  SettingsFeature
//
//  Created by Vladimir Gusev on 28.04.2026.
//

import SwiftUI
import Theme

struct AboutView: View {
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
                    tone: .info
                )
                SettingsSeparator()
                SettingsValueRow(
                    title: "Korean origin",
                    value: "암기 — memorization",
                    systemImage: "character.book.closed",
                    tone: .mature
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
                creditLink("Anki engine", repo: "JSchoreels/anki", icon: "shippingbox")
                SettingsSeparator()
                creditLink("RWKV models", repo: "JSchoreels/anki-rwkv", icon: "brain")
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
                SettingsValueRow(title: title, value: value, systemImage: icon, tone: .accent)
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
