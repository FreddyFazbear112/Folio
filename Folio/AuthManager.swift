import SwiftUI
import FirebaseCore
import FirebaseAuth
import GoogleSignIn
import UIKit
import AuthenticationServices
import Security

@MainActor
final class AuthManager: ObservableObject {
    @Published private(set) var user: FirebaseAuth.User?
    @Published var errorMessage: String?
    @Published private(set) var isConfigured = false
    private var listener: AuthStateDidChangeListenerHandle?

    init() {
        if Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist") != nil {
            FirebaseApp.configure()
            isConfigured = true
            user = Auth.auth().currentUser
            listener = Auth.auth().addStateDidChangeListener { [weak self] _, user in
                Task { @MainActor in self?.user = user }
            }
        }
    }

    func signInWithGoogle() {
        guard isConfigured else {
            errorMessage = "Google sign-in needs your Firebase GoogleService-Info.plist. Add it to the Folio app target, then try again."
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


struct SteamGame: Decodable, Identifiable {
    let appid: Int
    let name: String
    let playtimeForever: Int
    let imgIconURL: String?

    var id: Int { appid }
    var hoursPlayed: Int { playtimeForever / 60 }
    var headerURL: URL? { URL(string: "https://cdn.akamai.steamstatic.com/steam/apps/\(appid)/header.jpg") }

    enum CodingKeys: String, CodingKey {
        case appid, name
        case playtimeForever = "playtime_forever"
        case imgIconURL = "img_icon_url"
    }
}

private struct SteamLibraryResponse: Decodable {
    let games: [SteamGame]
}

struct SteamAchievement: Decodable, Identifiable {
    let apiname: String
    let achieved: Int
    let name: String?
    let description: String?
    var id: String { apiname }
}

private struct SteamAchievementsResponse: Decodable {
    let achievements: [SteamAchievement]
}

enum SteamAPIError: LocalizedError {
    case notConnected, requestFailed
    var errorDescription: String? {
        switch self {
        case .notConnected: return "Connect your Steam account to see your games."
        case .requestFailed: return "Steam couldn't load this data. Check your profile privacy settings and try again."
        }
    }
}

struct SteamProfile: Decodable {
    let steamid: String
    let personaname: String
    let profileurl: String
    let avatarfull: String?
}

private struct SteamSessionResponse: Decodable {
    let token: String
    let profile: SteamProfile
}
private struct SteamMeResponse: Decodable { let profile: SteamProfile }

@MainActor
final class SteamAuthManager: NSObject, ObservableObject, ASWebAuthenticationPresentationContextProviding {
    @Published private(set) var profile: SteamProfile?
    @Published private(set) var isLoading = false
    @Published var errorMessage: String?
    private var webSession: ASWebAuthenticationSession?

    private var apiBaseURL: URL? {
        let raw = Bundle.main.object(forInfoDictionaryKey: "FOLIO_API_BASE_URL") as? String ?? "https://folio-api-m99f.onrender.com"
        guard let url = URL(string: raw), url.scheme == "https" else { return nil }
        return url
    }

    func signIn() {
        guard let base = apiBaseURL,
              var components = URLComponents(url: base.appendingPathComponent("v1/steam/auth"), resolvingAgainstBaseURL: false) else {
            errorMessage = "Folio's Steam sign-in server isn't configured."
            return
        }
        components.queryItems = [URLQueryItem(name: "return_to", value: "folio://steam-auth")]
        guard let url = components.url else {
            errorMessage = "Folio couldn't prepare Steam sign-in."
            return
        }
        isLoading = true
        errorMessage = nil
        let session = ASWebAuthenticationSession(url: url, callbackURLScheme: "folio") { [weak self] callback, error in
            Task { @MainActor in
                guard let self else { return }
                if let error {
                    self.isLoading = false
                    if (error as? ASWebAuthenticationSessionError)?.code != .canceledLogin {
                        self.errorMessage = error.localizedDescription
                    }
                    return
                }
                guard let callback,
                      let ticket = URLComponents(url: callback, resolvingAgainstBaseURL: false)?
                        .queryItems?.first(where: { $0.name == "ticket" })?.value else {
                    self.isLoading = false
                    self.errorMessage = "Steam returned to Folio without a sign-in ticket. Please try again."
                    return
                }
                await self.exchange(ticket: ticket)
            }
        }
        session.presentationContextProvider = self
        session.prefersEphemeralWebBrowserSession = false
        webSession = session
        if !session.start() {
            isLoading = false
            errorMessage = "Folio couldn't open the Steam sign-in window."
        }
    }

    func restoreSession() async {
        guard profile == nil, let token = Self.readToken(), let base = apiBaseURL else { return }
        do {
            var request = URLRequest(url: base.appendingPathComponent("v1/steam/me"))
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            request.timeoutInterval = 15
            let (data, response) = try await URLSession.shared.data(for: request)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else {
                Self.deleteToken()
                return
            }
            profile = try JSONDecoder().decode(SteamMeResponse.self, from: data).profile
        } catch {
            errorMessage = "Couldn't restore your Steam connection. Check your internet connection."
        }
    }

    func signOut() {
        Self.deleteToken()
        profile = nil
        errorMessage = nil
    }

    func fetchLibrary() async throws -> [SteamGame] {
        guard let base = apiBaseURL, let token = Self.readToken() else {
            throw SteamAPIError.notConnected
        }
        var request = URLRequest(url: base.appendingPathComponent("v1/steam/library"))
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.timeoutInterval = 25
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            throw SteamAPIError.requestFailed
        }
        return try JSONDecoder().decode(SteamLibraryResponse.self, from: data).games
            .sorted { $0.playtimeForever > $1.playtimeForever }
    }

    func fetchAchievements(appID: Int) async throws -> [SteamAchievement] {
        guard let base = apiBaseURL, let token = Self.readToken() else {
            throw SteamAPIError.notConnected
        }
        var request = URLRequest(url: base.appendingPathComponent("v1/steam/achievements/\(appID)"))
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.timeoutInterval = 18
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            throw SteamAPIError.requestFailed
        }
        return (try JSONDecoder().decode(SteamAchievementsResponse.self, from: data).achievements)
            .sorted { $0.achieved > $1.achieved }
    }

    private func exchange(ticket: String) async {
        defer { isLoading = false; webSession = nil }
        guard let base = apiBaseURL else {
            errorMessage = "Folio's Steam sign-in server isn't configured."
            return
        }
        do {
            var request = URLRequest(url: base.appendingPathComponent("v1/steam/session"))
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.timeoutInterval = 20
            request.httpBody = try JSONSerialization.data(withJSONObject: ["ticket": ticket])
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                let message = (try? JSONSerialization.jsonObject(with: data) as? [String: Any])?["error"] as? String
                throw NSError(domain: "FolioSteam", code: (response as? HTTPURLResponse)?.statusCode ?? -1,
                              userInfo: [NSLocalizedDescriptionKey: message ?? "Steam sign-in couldn't be completed."])
            }
            let result = try JSONDecoder().decode(SteamSessionResponse.self, from: data)
            Self.saveToken(result.token)
            profile = result.profile
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .first(where: \.isKeyWindow) ?? UIWindow()
    }

    private static let keychainService = "com.folio.app.steam"
    private static let keychainAccount = "session-token"

    private static func saveToken(_ token: String) {
        deleteToken()
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: keychainAccount,
            kSecValueData as String: Data(token.utf8),
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        ]
        SecItemAdd(query as CFDictionary, nil)
    }

    private static func readToken() -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: keychainAccount,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    private static func deleteToken() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: keychainAccount
        ]
        SecItemDelete(query as CFDictionary)
    }
}
