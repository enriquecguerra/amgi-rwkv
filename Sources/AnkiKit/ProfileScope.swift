//
//  ProfileScope.swift
//  AnkiKit
//
//  Created by Vladimir Gusev on 20.08.2026.
//

import Foundation

/// The single anchor every per-profile scope in the app keys off.
///
/// Keychain items, sync preferences, and `AccountStore` use this key to stay
/// scoped to the active profile. `KeychainProfileScopingTests` verifies that
/// one profile cannot inherit another profile’s login.
public enum ProfileScope: Sendable {
    /// UserDefaults key holding the selected profile's id.
    public static let anchorKey = "amgi.selectedUser"

    /// Profile id used when no selection has been made, and by processes
    /// with no profile registry of their own (the watch app).
    public static let defaultID = "default"

    /// The active profile id as seen by this process. Processes with no
    /// profile registry of their own (the watch app) resolve to `defaultID`.
    public static func current() -> String {
        UserDefaults.standard.string(forKey: anchorKey) ?? defaultID
    }
}
