//
//  LoginSheet.swift
//  SyncFeature
//
//  Created by Vladimir Gusev on 27.03.2026.
//

import SwiftUI
import Theme
import AnkiKit
import AnkiClients
import AnkiSync

struct LoginSheet: View {
    @Environment(\.palette) private var palette

    @Binding var isPresented: Bool
    let onSuccess: () -> Void

    @State private var username = ""
    @State private var password = ""
    @State private var isLoading = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Group {
                    Section {
                        TextField("Username", text: $username)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                        SecureField("Password", text: $password)
                    }
                    if let errorMessage {
                        Section {
                            Text(errorMessage)
                                .foregroundStyle(palette.danger)
                                .amgiFont(.caption)
                        }
                    }
                    Section {
                        Button {
                            Task { await login() }
                        } label: {
                            if isLoading {
                                ProgressView().frame(maxWidth: .infinity)
                            } else {
                                Text("Sign In").frame(maxWidth: .infinity)
                            }
                        }
                        .disabled(username.isEmpty || password.isEmpty || isLoading)
                    }
                }
                .amgiFormRowBackground()
            }
            .scrollContentBackground(.hidden)
            .amgiPageBackground()
            .navigationTitle("Login")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { isPresented = false }
                }
            }
        }
    }

}

private extension LoginSheet {
    func login() async {
        isLoading = true
        errorMessage = nil
        do {
            _ = try await SyncClient.login(username: username, password: password)
            isPresented = false
            onSuccess()
        } catch let syncError as SyncError where syncError != .authFailed {
            errorMessage = syncError.localizedDescription
        } catch let validationError as SyncEndpoint.ValidationError {
            errorMessage = validationError.localizedDescription
        } catch {
            errorMessage = "Login failed. Check your username and password."
        }
        isLoading = false
    }
}

#if DEBUG

// MARK: - Preview

#Preview {
    LoginSheet(isPresented: .constant(true), onSuccess: {})
}
#endif
