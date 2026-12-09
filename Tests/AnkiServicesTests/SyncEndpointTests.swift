//
//  SyncEndpointTests.swift
//  AnkiServicesTests
//
//  Verifies that empty sync endpoints, cleartext HTTP, and official AnkiWeb
//  domains are rejected while valid self-hosted sync servers are accepted.
//

import Testing
import AnkiSync

@Suite struct SyncEndpointTests {
    @Test func rejectsEmptyAndWhitespaceEndpoints() {
        for raw in ["", "   ", "\n\t "] {
            #expect(throws: SyncEndpoint.ValidationError.empty) {
                _ = try SyncEndpoint.normalized(raw)
            }
        }
    }

    @Test func rejectsCleartextHttpEndpoints() {
        #expect(throws: SyncEndpoint.ValidationError.insecureScheme) {
            _ = try SyncEndpoint.normalized("http://sync.example.com")
        }
        #expect(throws: SyncEndpoint.ValidationError.insecureScheme) {
            _ = try SyncEndpoint.normalized("HTTP://sync.example.com")
        }
    }

    @Test func rejectsOfficialAnkiWebAndAnkiUserDomains() {
        let blocked = [
            "ankiweb.net",
            "https://ankiweb.net",
            "sync.ankiweb.net",
            "https://sync.ankiweb.net",
            "https://sync5.ankiweb.net/sync",
            "HTTPS://ANKIWEB.NET.",
            "https://sync.ankiweb.net:443/path",
            "ankiuser.net",
            "https://ankiuser.net",
            "https://sync.ankiuser.net",
            "https://user:pass@sync.ankiweb.net",
        ]
        for raw in blocked {
            #expect(throws: SyncEndpoint.ValidationError.ankiWebNotAllowed) {
                _ = try SyncEndpoint.normalized(raw)
            }
        }
    }

    @Test func acceptsValidSelfHostedEndpoints() throws {
        #expect(try SyncEndpoint.normalized("https://sync.example.com") == "https://sync.example.com")
        #expect(try SyncEndpoint.normalized("  sync.my-homelab.org  ") == "https://sync.my-homelab.org")
        #expect(try SyncEndpoint.normalized("https://my-ankiweb-clone.example.com") == "https://my-ankiweb-clone.example.com")
        #expect(try SyncEndpoint.normalized("https://192.168.1.50:27701") == "https://192.168.1.50:27701")
    }
}
