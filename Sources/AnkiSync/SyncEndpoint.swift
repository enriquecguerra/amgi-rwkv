//
//  SyncEndpoint.swift
//  AnkiSync
//
//  Created by Vladimir Gusev on 20.08.2026.
//

public import Foundation

/// Normalization and validation for the user-configured sync server URL.
///
/// Onboarding, the sync sheet, sync settings, Apple Watch login, and the sync
/// service all route through this validator so empty endpoints, cleartext HTTP,
/// and official AnkiWeb hosts are rejected everywhere.
public enum SyncEndpoint: Sendable {
    public enum ValidationError: LocalizedError, Equatable, Sendable {
        case empty
        case insecureScheme
        case malformed
        case ankiWebNotAllowed

        public var errorDescription: String? {
            switch self {
            case .empty:
                return "Enter a self-hosted sync server address."
            case .insecureScheme:
                return """
                    http:// sends your username, password, and sync key in \
                    cleartext. Use https://.
                    """
            case .malformed:
                return "That doesn't look like a valid server address."
            case .ankiWebNotAllowed:
                return """
                    Official AnkiWeb servers are not supported in this fork. \
                    Use a self-hosted Anki-compatible sync server instead.
                    """
            }
        }
    }

    private static let blockedAnkiWebDomains = [
        "ankiweb.net",
        "ankiuser.net",
    ]

    /// Returns true when the given hostname targets an official AnkiWeb domain
    /// or any of its subdomains.
    public static func isOfficialAnkiWebHost(_ host: String) -> Bool {
        var normalizedHost = host
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
        while normalizedHost.hasSuffix(".") {
            normalizedHost.removeLast()
        }
        guard !normalizedHost.isEmpty else { return false }
        return blockedAnkiWebDomains.contains { domain in
            normalizedHost == domain || normalizedHost.hasSuffix("." + domain)
        }
    }

    /// Trims, defaults a missing scheme to https, rejects cleartext HTTP, and
    /// rejects official AnkiWeb domains.
    ///
    /// The `http://` rejection matters more than it looks: App Transport
    /// Security does not cover this traffic. ATS governs
    /// NSURLSession/CFNetwork, but sync goes out through the Rust HTTP
    /// client inside AnkiRustLib, so the platform provides no backstop
    /// here, and credentials really would travel in the clear.
    public static func normalized(_ raw: String) throws(ValidationError) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw .empty }

        let lowered = trimmed.lowercased()
        if lowered.hasPrefix("http://") { throw .insecureScheme }

        let withScheme = lowered.hasPrefix("https://") ? trimmed : "https://" + trimmed
        guard let url = URL(string: withScheme),
              let host = url.host,
              !host.isEmpty else {
            throw .malformed
        }
        if isOfficialAnkiWebHost(host) {
            throw .ankiWebNotAllowed
        }
        return withScheme
    }
}
