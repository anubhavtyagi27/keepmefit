import Foundation
import AuthenticationServices
import Combine

@MainActor
class AuthManager: ObservableObject {
    @Published var isAuthenticated = false
    @Published var currentUser: User?
    @Published var userEmail: String?
    
    private let apiClient = APIClient.shared
    
    init() {
        checkExistingSession()
    }
    
    func checkExistingSession() {
        if let token = UserDefaults.standard.string(forKey: "authToken"),
           let userData = UserDefaults.standard.data(forKey: "currentUser"),
           let user = try? JSONDecoder().decode(User.self, from: userData) {
            self.currentUser = user
            self.userEmail = user.email
            self.isAuthenticated = true
        }
    }
    
    func handleAuthorization(_ authorization: ASAuthorization) {
        guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential else {
            return
        }
        
        guard let identityToken = credential.identityToken,
              let tokenString = String(data: identityToken, encoding: .utf8) else {
            return
        }
        
        var name: String?
        if let fullName = credential.fullName {
            let firstName = fullName.givenName ?? ""
            let lastName = fullName.familyName ?? ""
            name = "\(firstName) \(lastName)".trimmingCharacters(in: .whitespaces)
            if name?.isEmpty == true { name = nil }
        }
        
        let email = credential.email
        
        Task {
            do {
                let response = try await apiClient.signInWithApple(
                    identityToken: tokenString,
                    userName: name,
                    userEmail: email
                )
                
                if let user = response.user {
                    self.currentUser = user
                    self.userEmail = user.email
                    
                    if let token = response.token {
                        UserDefaults.standard.set(token, forKey: "authToken")
                    }
                    
                    if let userData = try? JSONEncoder().encode(user) {
                        UserDefaults.standard.set(userData, forKey: "currentUser")
                    }
                }
                
                self.isAuthenticated = true
                
            } catch {
                print("Sign in error: \(error)")
                self.isAuthenticated = true
            }
        }
    }
    
    func signOut() {
        UserDefaults.standard.removeObject(forKey: "authToken")
        UserDefaults.standard.removeObject(forKey: "currentUser")
        currentUser = nil
        userEmail = nil
        isAuthenticated = false
    }
}

struct AuthResponse: Codable {
    let success: Bool
    let user: User?
    let token: String?
}
