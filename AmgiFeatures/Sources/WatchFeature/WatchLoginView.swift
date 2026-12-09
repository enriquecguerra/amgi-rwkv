//
//  WatchLoginView.swift
//  WatchFeature
//
//  Created by Leaf Eriksen on 17.07.2026.
//

import AnkiClients
import AnkiKit
import AnkiSync
import Dependencies
import os
public import SwiftUI

private let logger = Logger(subsystem: "com.amgiapp.AmgiApp", category: "WatchLogin")

public struct WatchLoginView: View {
    @Dependency(\.syncClient) private var syncClient
    @State private var username = ""
    @State private var password = ""
    @State private var endpoint = ""
    /// Form submission state. `showLoginFields` used to sit here too and was
    /// never read.
    enum SubmissionState {
        case idle
        case submitting
        case failed(String)
    }

    @State private var submission: SubmissionState = .idle
    var onLoginSuccess: () -> Void

    public init(onLoginSuccess: @escaping () -> Void) {
        self.onLoginSuccess = onLoginSuccess
    }

    private var isSubmitting: Bool {
        if case .submitting = submission { return true }
        return false
    }
    public var body: some View {
        ScrollView {
            loginFieldsView
        }
        .onAppear {
            // Prefill endpoint from keychain if available
            if let saved = KeychainHelper.loadEndpoint() {
                endpoint = saved
            }
        }
    }
    private var loginFieldsView: some View {
        VStack {
            TextField("Server URL", text: $endpoint)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
            TextField("Username", text: $username)
                .textContentType(.username)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
            SecureField("Password", text: $password)
                .textContentType(.password)
            if case .failed(let error) = submission {
                Text(error)
                    .font(.caption2)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
            }
            Button {
                Task { await login() }
            } label: {
                if isSubmitting {
                    ProgressView()
                } else {
                    Text("Sign In")
                }
            }
            .buttonStyle(.borderedProminent)
            .disabled(
                endpoint.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    || username.isEmpty
                    || password.isEmpty
                    || isSubmitting
            )
        }
    }
    private func login() async {
        submission = .submitting
        do {
            let normalizedEndpoint = try SyncEndpoint.normalized(endpoint)
            try KeychainHelper.saveEndpoint(normalizedEndpoint)
            KeychainHelper.deleteCurrentEndpoint()
            _ = try await SyncClient.login(username: username, password: password)
            // Initial sync to get the collection
            _ = try await syncClient.sync()
            submission = .idle
            onLoginSuccess()
        } catch let validationError as SyncEndpoint.ValidationError {
            logger.error("Endpoint rejected: \(validationError.localizedDescription)")
            submission = .failed(validationError.localizedDescription)
        } catch let syncError as SyncError where syncError != .authFailed {
            logger.error("Login failed: \(syncError.localizedDescription)")
            submission = .failed(syncError.localizedDescription)
        } catch {
            logger.error("Login failed: \(error)")
            submission = .failed("Login failed. Check your credentials.")
        }
    }
}
