import SwiftUI
import AuthenticationServices

struct OnboardingView: View {
    @EnvironmentObject var authManager: AuthManager
    @State private var showingError = false
    @State private var errorMessage = ""
    
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color.green.opacity(0.3), Color.blue.opacity(0.2)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            VStack(spacing: 40) {
                Spacer()
                
                VStack(spacing: 16) {
                    Image(systemName: "heart.text.square.fill")
                        .font(.system(size: 80))
                        .foregroundStyle(.green.gradient)
                        .symbolEffect(.pulse, options: .repeating)
                    
                    Text("keepmefit")
                        .font(.system(size: 42, weight: .bold, design: .rounded))
                        .foregroundStyle(.primary)
                    
                    Text("Track your calories,\nachieve your goals")
                        .font(.title3)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.secondary)
                }
                
                Spacer()
                
                VStack(spacing: 20) {
                    FeatureRow(icon: "camera.fill", title: "Snap & Track", description: "Take a photo of your meal")
                    FeatureRow(icon: "waveform", title: "Voice Logging", description: "Just speak to log food")
                    FeatureRow(icon: "barcode.viewfinder", title: "Barcode Scanner", description: "Scan packaged foods")
                    FeatureRow(icon: "heart.fill", title: "Apple Health", description: "Sync weight & activity")
                }
                .padding(.horizontal, 32)
                
                Spacer()
                
                SignInWithAppleButton(.signIn) { request in
                    request.requestedScopes = [.fullName, .email]
                } onCompletion: { result in
                    switch result {
                    case .success(let authorization):
                        authManager.handleAuthorization(authorization)
                    case .failure(let error):
                        errorMessage = error.localizedDescription
                        showingError = true
                    }
                }
                .signInWithAppleButtonStyle(.black)
                .frame(height: 54)
                .cornerRadius(12)
                .padding(.horizontal, 40)

                #if DEBUG
                Button {
                    authManager.isAuthenticated = true
                } label: {
                    Text("Skip for now")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.bottom, 40)
                #else
                Spacer().frame(height: 40)
                #endif
            }
        }
        .alert("Sign In Error", isPresented: $showingError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(errorMessage)
        }
    }
}

struct FeatureRow: View {
    let icon: String
    let title: String
    let description: String
    
    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(.green)
                .frame(width: 40)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline)
                Text(description)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
        }
    }
}

#Preview {
    OnboardingView()
        .environmentObject(AuthManager())
}
