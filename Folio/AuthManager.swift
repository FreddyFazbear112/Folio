import Foundation
import Combine

/// Account services are intentionally paused while Folio is being completed
/// as a local-first app. This lightweight model keeps the UI independent of
/// Firebase and allows account support to be reintroduced later.
struct FolioLocalUser {
    let uid: String
    let displayName: String?
    let email: String?
    let photoURL: URL?
    let isEmailVerified: Bool
}

@MainActor
final class AuthManager: ObservableObject {
    @Published private(set) var user: FolioLocalUser?
    @Published var errorMessage: String?
    var isConfigured: Bool { false }

    func signInWithGoogle() {
        errorMessage = "Online accounts are temporarily paused. Your local Folio library is ready to use."
    }

    func signOut() {
        user = nil
    }
}
