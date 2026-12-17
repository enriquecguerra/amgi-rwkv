//
//  ReviewPreferences.swift
//  AppCore
//
//  Created by Vladimir Gusev on 08.08.2026.
//

import AnkiKit
public import Foundation

public enum ReviewPreferences {
    public static let queueRefreshInterval: Duration = .seconds(600)

    public enum Keys {
        public static let playAudioInSilentMode = "review_pref_play_audio_in_silent_mode"
        public static let showCorrectnessSymbols = "review_pref_show_correctness_symbols"
        public static let cardRenderEngine = "review_pref_card_render_engine"
        public static let templateRenderOverrides = "review_pref_template_render_overrides"
        public static let showRemainingDays = "review_pref_show_remaining_days"
        public static let showNextReviewTime = "review_pref_show_next_review_time"
        public static let openLinksExternally = "review_pref_open_links_externally"
        public static let hideReviewerBars = "review_pref_hide_reviewer_bars"
        public static let hideTopReviewerBar = "review_pref_hide_top_reviewer_bar"
        public static let hideBottomReviewerBar = "review_pref_hide_bottom_reviewer_bar"
        public static let tapToShowRatingBar = "review_pref_tap_to_show_rating_bar"
        public static let matchBothReviewerBars = "review_pref_match_both_reviewer_bars"
        public static let matchTopReviewerBar = "review_pref_match_top_reviewer_bar"
        public static let matchBottomReviewerBar = "review_pref_match_bottom_reviewer_bar"
        public static let hideReviewerTopControls = "review_pref_hide_reviewer_top_controls"
        public static let hideReviewStatusBar = "review_pref_hide_review_status_bar"
        public static let showRevealButton = "review_pref_show_reveal_button"
        public static let cardAppearanceStartMode = "review_pref_card_appearance_start_mode"
        public static let cardAppearanceDefaultOLED = "review_pref_card_appearance_default_oled"
        public static let cardAppearanceDefaultCompact = "review_pref_card_appearance_default_compact"
        public static let cardAppearanceOLED = "review_pref_card_appearance_oled"
        public static let cardAppearanceCompact = "review_pref_card_appearance_compact"
        public static let cardAppearanceDeckPresets = "review_pref_card_appearance_deck_presets"
    }
}

public enum CardAppearanceStartMode: String, CaseIterable, Identifiable, Sendable {
    case cardDefault
    case rememberLast
    case alwaysCustom

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .cardDefault: "Card template default"
        case .rememberLast: "Remember last used"
        case .alwaysCustom: "Always use defaults"
        }
    }
}

public struct CardAppearanceDeckPreset: Codable, Equatable, Sendable {
    public var oled: Bool
    public var compact: Bool

    public init(oled: Bool, compact: Bool) {
        self.oled = oled
        self.compact = compact
    }
}

public enum CardAppearancePresets {
    public static func decode(_ raw: String) -> [String: CardAppearanceDeckPreset] {
        guard let data = raw.data(using: .utf8),
              let dict = try? JSONDecoder().decode([String: CardAppearanceDeckPreset].self, from: data)
        else { return [:] }
        return dict
    }

    public static func encode(_ presets: [String: CardAppearanceDeckPreset]) -> String {
        guard let data = try? JSONEncoder().encode(presets),
              let str = String(data: data, encoding: .utf8)
        else { return "{}" }
        return str
    }

    /// Resolves the nearest preset matching `deckFullName` or any parent deck in its "::" hierarchy.
    public static func resolve(
        forDeckFullName deckFullName: String,
        in presets: [String: CardAppearanceDeckPreset]
    ) -> CardAppearanceDeckPreset? {
        guard !deckFullName.isEmpty, !presets.isEmpty else { return nil }
        var candidate = deckFullName
        while true {
            if let hit = presets[candidate] { return hit }
            guard let range = candidate.range(of: "::", options: .backwards) else { return nil }
            candidate = String(candidate[..<range.lowerBound])
        }
    }
}

public enum AppearancePreferences {
    public enum Keys {
        public static let appFont = "appFont"
    }
}

public enum StudyPresentationPreferences {
    public static let todayLayoutKey = "today_summary_layout"
    public static let todayCountKey = "today_summary_count"
    public static let statsDefaultPeriodKey = "stats_default_period"
    public static let statsLastPeriodKey = "stats_last_period"
    public static let resumeLastPeriod = "resume"

    public enum TodayLayout: String {
        case ring, card
        /// Hides every count, progress indicator and deck list on Today.
        case focus
    }

    public enum TodayCount: String {
        case filtered, unfiltered
    }
}

public enum CodeEditorPreferences {
    public enum Keys {
        public static let fontSize = "codeEditor_fontSize"
        public static let fontFamily = "codeEditor_fontFamily"
    }

    public static let defaultFontSize: Double = 14
    public static let defaultFontFamily = "Menlo"
}

public enum SyncPreferences {
    public enum Keys {
        public static let modeBase = "syncMode"
        public static let syncMediaBase = "sync_pref_sync_media"
        public static let ioTimeoutSecsBase = "sync_pref_io_timeout_secs"
        public static let mediaLastLogBase = "sync_pref_media_last_log"
        public static let mediaLastSyncedAtBase = "sync_pref_media_last_synced_at"
        public static let lastCollectionSyncedAtBase = "sync_pref_collection_last_synced_at"
        public static let needsFullSyncBase = "sync_pref_needs_full_sync"

        public static func modeForCurrentUser() -> String {
            scoped(modeBase)
        }

        public static func syncMediaForCurrentUser() -> String {
            scoped(syncMediaBase)
        }

        public static func ioTimeoutSecsForCurrentUser() -> String {
            scoped(ioTimeoutSecsBase)
        }

        public static func mediaLastLogForCurrentUser() -> String {
            scoped(mediaLastLogBase)
        }

        public static func mediaLastSyncedAtForCurrentUser() -> String {
            scoped(mediaLastSyncedAtBase)
        }

        public static func lastCollectionSyncedAtForCurrentUser() -> String {
            scoped(lastCollectionSyncedAtBase)
        }

        public static func needsFullSyncForCurrentUser() -> String {
            scoped(needsFullSyncBase)
        }
    }

    public enum Mode: String, CaseIterable, Identifiable {
        case official
        case custom
        case local

        public var id: String { rawValue }
    }

    public enum Timeout: Int, CaseIterable, Identifiable {
        case seconds15 = 15
        case seconds30 = 30
        case seconds60 = 60
        case seconds120 = 120

        public static let defaultValue = seconds60.rawValue

        public var id: Int { rawValue }
    }

    public static func resolvedMode(_ rawValue: String) -> Mode {
        Mode(rawValue: rawValue) ?? .local
    }

    public static func resolvedTimeout(_ rawValue: Int) -> Timeout {
        Timeout(rawValue: rawValue) ?? .seconds60
    }

    public static func recordMediaSyncLog(_ message: String, date: Date = .now) {
        UserDefaults.standard.set(message, forKey: Keys.mediaLastLogForCurrentUser())
        UserDefaults.standard.set(date.timeIntervalSince1970, forKey: Keys.mediaLastSyncedAtForCurrentUser())
    }
}

private extension SyncPreferences.Keys {
    static func scoped(_ base: String) -> String {
        "\(base)__\(SyncPreferences.currentProfileID())"
    }
}

private extension SyncPreferences {
    static func currentProfileID() -> String {
        let selectedUser = ProfileScope.current()
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-_"))
        let mapped = selectedUser.unicodeScalars.map { scalar -> Character in
            allowed.contains(scalar) ? Character(scalar) : "_"
        }
        let profile = String(mapped).trimmingCharacters(in: CharacterSet(charactersIn: "_"))
        return profile.isEmpty ? "default" : profile
    }
}
