//
//  SyncService.swift
//  AnkiServices
//
//  Created by Vladimir Gusev on 27.03.2026.
//

import AnkiBackend
import AnkiProtoBridge
import AnkiSync
public import AnkiKit
public import Dependencies
import DependenciesMacros
import Foundation
import Logging

private let logger = Logger(label: "com.ankiapp.sync.service")

private func validatedSyncEndpoint(_ raw: String) throws -> String {
    do {
        return try SyncEndpoint.normalized(raw)
    } catch {
        throw SyncError(message: error.localizedDescription)
    }
}

@DependencyClient
public struct SyncService: Sendable {
    public var sync: @Sendable (_ endpoint: String, _ hostKey: String) async throws -> SyncSummary
    public var fullSync: @Sendable (_ endpoint: String, _ hostKey: String, _ direction: SyncDirection, _ syncMedia: Bool) async throws -> Void
    public var mediaSyncStatus: @Sendable () async throws -> MediaSyncStatus
    public var abortMediaSync: @Sendable () async throws -> Void
    public var abortSync: @Sendable () async throws -> Void
    public var login: @Sendable (_ endpoint: String, _ username: String, _ password: String) async throws -> String
}

extension SyncService: DependencyKey {
    public static let liveValue: Self = {
        @Dependency(\.ankiBackend) var backend
        return Self(
            sync: { endpoint, hostKey in
                let validatedEndpoint = try validatedSyncEndpoint(endpoint)
                var auth = SyncAuth(hkey: hostKey, endpoint: validatedEndpoint)

                do {
                    let result = try await backend.invoke(.syncCollection(auth: auth, syncMedia: true))
                    logger.info("SyncCollection: required=\(result.required), message='\(result.serverMessage)'")

                    if let newEndpoint = result.newEndpoint {
                        let validatedRedirect = try validatedSyncEndpoint(newEndpoint)
                        auth = SyncAuth(hkey: auth.hkey, endpoint: validatedRedirect)
                        // Persist shard redirects emitted on the meta path so
                        // later FullUploadOrDownload calls hit the shard directly.
                        try KeychainHelper.saveCurrentEndpoint(validatedRedirect)
                    }

                    switch result.required {
                    case .noChanges, .normalSync:
                        return SyncSummary()

                    case .fullSync:
                        logger.info("Full sync required - user must choose direction")
                        throw SyncError.fullSyncRequired

                    case .fullDownload:
                        logger.info("Full download required (local collection empty)")
                        try await backend.invoke(.fullUploadOrDownload(
                            auth: auth, upload: false, serverUsn: result.serverMediaUsn
                        ))
                        let problems = try await backendOffload { try backend.invoke(.checkDatabase) }
                        if !problems.isEmpty {
                            logger.notice("checkDatabase found problems after full download: \(problems)")
                        }
                        return SyncSummary()

                    case .fullUpload:
                        logger.info("Full upload required - user must confirm")
                        throw SyncError.fullUploadRequired

                    case .unrecognized(let v):
                        // Reporting success here would tell the user their
                        // work is safe when nothing was transferred.
                        logger.error("Unrecognized sync state: \(v)")
                        throw SyncError(message: "The server reported an unrecognized sync state (\(v)). Nothing was transferred.")
                    }
                } catch let error as BackendError {
                    logger.error("Sync error: \(error.message)")
                    if error.isSyncAuthError { throw SyncError.authFailed }
                    throw SyncError(message: error.message)
                }
            },
            fullSync: { endpoint, hostKey, direction, syncMedia in
                let validatedEndpoint = try validatedSyncEndpoint(endpoint)
                let auth = SyncAuth(hkey: hostKey, endpoint: validatedEndpoint)
                do {
                    try await backend.invoke(.fullUploadOrDownload(
                        auth: auth, upload: direction == .upload, serverUsn: nil
                    ))
                    // serverUsn 0 would claim a known media version, so SyncMedia fetches the real one.
                    if syncMedia { try await backend.invoke(.syncMedia(auth: auth)) }
                } catch let error as BackendError {
                    if error.isSyncAuthError { throw SyncError.authFailed }
                    throw SyncError(message: error.message)
                }
            },
            mediaSyncStatus: {
                do {
                    return try await backend.invoke(.mediaSyncStatus)
                } catch let error as BackendError {
                    throw SyncError(message: error.message)
                }
            },
            abortMediaSync: {
                do {
                    try await backend.invoke(.abortMediaSync)
                } catch let error as BackendError {
                    throw SyncError(message: error.message)
                }
            },
            abortSync: {
                do {
                    try await backend.invoke(.abortSync)
                } catch let error as BackendError {
                    throw SyncError(message: error.message)
                }
            },
            login: { endpoint, username, password in
                let validatedEndpoint = try validatedSyncEndpoint(endpoint)
                do {
                    let hkey = try await backend.invoke(.syncLogin(
                        endpoint: validatedEndpoint, username: username, password: password
                    ))
                    logger.info("Login successful for \(username)")
                    return hkey
                } catch let error as BackendError {
                    logger.error("Login failed: \(error.message)")
                    throw SyncError.authFailed
                }
            }
        )
    }()
}

extension SyncService: TestDependencyKey {
    public static let testValue = SyncService()
}

extension DependencyValues {
    public var syncService: SyncService {
        get { self[SyncService.self] }
        set { self[SyncService.self] = newValue }
    }
}
