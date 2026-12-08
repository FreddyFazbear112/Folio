import SwiftUI
import FirebaseCore
import FirebaseAuth
import GoogleSignIn
import UIKit

@MainActor
final class AuthManager: ObservableObject {
    @Published private(set) var user: FirebaseAuth.User?
    @Published var errorMessage: String?
    @Published private(set) var isConfigured = false
    private var listener: AuthStateDidChangeListenerHandle?

    init() {
        guard let configPath = Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist"),
              let config = NSDictionary(contentsOfFile: configPath) as? [String: Any] else {
            errorMessage = "Folio could not find GoogleService-Info.plist inside the installed app. This build cannot connect to Firebase."
            return
        }
        let requiredKeys = ["API_KEY", "GOOGLE_APP_ID", "CLIENT_ID", "REVERSED_CLIENT_ID", "PROJECT_ID", "BUNDLE_ID"]
        let missingKeys = requiredKeys.filter {
            guard let value = config[$0] as? String else { return true }
            return value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
        guard missingKeys.isEmpty else {
            errorMessage = "Folio's Firebase configuration is incomplete (missing \(missingKeys.joined(separator: ", "))). Rebuild with the correct GoogleService-Info.plist."
            return
        }
        guard (config["BUNDLE_ID"] as? String) == Bundle.main.bundleIdentifier else {
            errorMessage = "This Firebase plist belongs to a different iOS bundle ID. Folio needs com.folio.app."
            return
        }
        if FirebaseApp.app() == nil { FirebaseApp.configure() }
        isConfigured = true
        user = Auth.auth().currentUser
        listener = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            Task { @MainActor in self?.user = user }
        }
    }

    func signInWithGoogle() {
        errorMessage = nil
        guard isConfigured else {
            if errorMessage == nil {
                errorMessage = "Firebase is not configured in this Folio build. The GoogleService-Info.plist must be bundled with the app."
            }
            return
        }
        guard let clientID = FirebaseApp.app()?.options.clientID else {
            errorMessage = "The Firebase client ID is missing. Check your GoogleService-Info.plist."
            return
        }
        guard let presenter = Self.topViewController() else {
            errorMessage = "Folio couldn't open the Google sign-in window. Please try again."
            return
        }
        GIDSignIn.sharedInstance.configuration = GIDConfiguration(clientID: clientID)
        GIDSignIn.sharedInstance.signIn(withPresenting: presenter) { [weak self] result, error in
            if let error {
                Task { @MainActor in self?.errorMessage = error.localizedDescription }
                return
            }
            guard let user = result?.user,
                  let idToken = user.idToken?.tokenString else {
                Task { @MainActor in self?.errorMessage = "Google didn't return an ID token." }
                return
            }
            let credential = GoogleAuthProvider.credential(
                withIDToken: idToken,
                accessToken: user.accessToken.tokenString
            )
            Auth.auth().signIn(with: credential) { authResult, error in
                Task { @MainActor in
                    if let error { self?.errorMessage = error.localizedDescription }
                    else { self?.user = authResult?.user }
                }
            }
        }
    }

    func signOut() {
        do {
            try Auth.auth().signOut()
            GIDSignIn.sharedInstance.signOut()
            user = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private static func topViewController() -> UIViewController? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let root = scenes.flatMap(\.windows).first(where: \.isKeyWindow)?.rootViewController
        var top = root
        while let presented = top?.presentedViewController { top = presented }
        return top
    }
}
