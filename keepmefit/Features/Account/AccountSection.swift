import AuthenticationServices
import CryptoKit
import SwiftData
import SwiftUI

/// Sign in, sync and account deletion, shown inside Settings.
struct AccountSection: View {
    @Environment(\.modelContext) private var context
    @Environment(\.colorScheme) private var colorScheme
    @Environment(CloudSync.self) private var cloud
    @State private var nonce = ""
    @State private var isConfirmingDelete = false

    var body: some View {
        if cloud.client != nil {
            Section {
                if cloud.isSignedIn {
                    Button(cloud.isSyncing ? "Syncing…" : "Sync now") {
                        Task { await cloud.sync(context) }
                    }
                    .disabled(cloud.isSyncing)
                    if let date = cloud.lastSynced {
                        LabeledContent("Last synced", value: date.formatted(date: .omitted, time: .shortened))
                    }
                    Button("Sign out") { Task { await cloud.signOut() } }
                    Button("Delete account", role: .destructive) { isConfirmingDelete = true }
                        .confirmationDialog("Delete your account?", isPresented: $isConfirmingDelete,
                                            titleVisibility: .visible) {
                            Button("Delete account", role: .destructive) { Task { await cloud.deleteAccount() } }
                        } message: {
                            Text("Everything stored on the server is removed. What is on this phone stays.")
                        }
                } else {
                    SignInWithAppleButton(.signIn) { request in
                        nonce = UUID().uuidString
                        request.nonce = SHA256.hash(data: Data(nonce.utf8))
                            .map { String(format: "%02x", $0) }.joined()
                    } onCompletion: { result in
                        complete(result)
                    }
                    .signInWithAppleButtonStyle(colorScheme == .dark ? .white : .black)
                    .frame(height: 44)
                }
            } header: {
                Text("Account")
            } footer: {
                Text(cloud.errorMessage ?? (cloud.isSignedIn
                    ? "Your recipes, plans and logs are backed up and shared between your devices."
                    : "Sign in to back up your data and use estimates. The app works without it."))
            }
        }
    }

    private func complete(_ result: Result<ASAuthorization, any Error>) {
        guard case .success(let authorization) = result,
              let credential = authorization.credential as? ASAuthorizationAppleIDCredential,
              let token = credential.identityToken.flatMap({ String(data: $0, encoding: .utf8) })
        else { return }  // Cancelling needs no message.
        Task { await cloud.signIn(idToken: token, nonce: nonce, context: context) }
    }
}
