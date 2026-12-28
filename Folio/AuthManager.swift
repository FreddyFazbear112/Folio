import SwiftUI
import FirebaseCore
import FirebaseAuth
import GoogleSignIn
import UIKit
import AuthenticationServices
import Security
import WebKit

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


struct SteamStoreGameDetails: Decodable {
    let name: String?
    let type: String?
    let shortDescription: String?
    let fullDescription: String?
    let headerImage: String?
    let background: String?
    let backgroundRaw: String?
    let website: String?
    let developers: [String]?
    let publishers: [String]?
    let genres: [SteamStoreGenre]?
    let categories: [SteamStoreCategory]?
    let metacritic: SteamStoreMetacritic?
    let platforms: SteamStorePlatforms?
    let priceOverview: SteamStorePriceOverview?
    let recommendations: SteamStoreRecommendations?
    let releaseDate: SteamStoreReleaseDate?
    let screenshots: [SteamStoreScreenshot]?

    var backgroundURL: URL? { URL(string: backgroundRaw ?? background ?? headerImage ?? "") }
    var displayDescription: String? {
        let source = fullDescription?.isEmpty == false ? fullDescription : shortDescription
        guard let source else { return nil }
        return source
            .replacingOccurrences(of: "<[^>]+>", with: " ", options: .regularExpression)
            .replacingOccurrences(of: "&nbsp;", with: " ")
            .replacingOccurrences(of: "&amp;", with: "&")
            .replacingOccurrences(of: "&quot;", with: "\"")
            .replacingOccurrences(of: "&#39;", with: "'")
            .replacingOccurrences(of: "&lt;", with: "<")
            .replacingOccurrences(of: "&gt;", with: ">")
            .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    enum CodingKeys: String, CodingKey {
        case name, type, website, developers, publishers, genres, categories, metacritic, platforms, recommendations, screenshots, background
        case shortDescription = "short_description"
        case fullDescription = "detailed_description"
        case headerImage = "header_image"
        case backgroundRaw = "background_raw"
        case priceOverview = "price_overview"
        case releaseDate = "release_date"
    }
}
struct SteamStoreGenre: Decodable, Identifiable {
    let id: String
    let description: String
}
struct SteamStoreCategory: Decodable, Identifiable {
    let id: Int
    let description: String
}
struct SteamStoreMetacritic: Decodable {
    let score: Int?
    let url: String?
}
struct SteamStorePlatforms: Decodable {
    let windows: Bool?
    let mac: Bool?
    let linux: Bool?
}
struct SteamStorePriceOverview: Decodable {
    let currency: String?
    let initial: Int?
    let final: Int?
    let discountPercent: Int?
    enum CodingKeys: String, CodingKey {
        case currency, initial, final
        case discountPercent = "discount_percent"
    }
}
struct SteamStoreRecommendations: Decodable { let total: Int? }
struct SteamStoreReleaseDate: Decodable { let date: String? }
struct SteamStoreScreenshot: Decodable, Identifiable {
    let id: Int
    let pathFull: String
    var fullURL: URL? { URL(string: pathFull) }
    enum CodingKeys: String, CodingKey { case id; case pathFull = "path_full" }
}
private struct SteamStoreEnvelope: Decodable {
    let success: Bool
    let data: SteamStoreGameDetails?
}

private struct SteamLibraryResponse: Decodable {
    let games: [SteamGame]
}

struct SteamAchievement: Decodable, Identifiable {
    let apiname: String
    let achieved: Int
    let name: String?
    let description: String?
    let icon: String?
    let iconGray: String?
    let unlockTime: Int?
    var id: String { apiname }
    enum CodingKeys: String, CodingKey {
        case apiname, achieved, name, description, icon
        case iconGray = "icongray"
        case unlockTime = "unlocktime"
    }
}

private struct SteamAchievementsResponse: Decodable {
    let achievements: [SteamAchievement]
}

private struct SteamGlobalAchievement: Decodable {
    let name: String
    let percent: Double

    enum CodingKeys: String, CodingKey { case name, percent }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        name = try values.decode(String.self, forKey: .name)
        if let number = try? values.decode(Double.self, forKey: .percent) {
            percent = number
        } else {
            let raw = try values.decode(String.self, forKey: .percent)
            guard let number = Double(raw) else {
                throw DecodingError.dataCorruptedError(forKey: .percent, in: values, debugDescription: "Invalid Steam percentage")
            }
            percent = number
        }
    }
}
private struct SteamGlobalAchievementEnvelope: Decodable {
    struct Payload: Decodable { let achievements: [SteamGlobalAchievement] }
    let achievementpercentages: Payload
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
        isLoading = true
        defer { isLoading = false }
        do {
            var request = URLRequest(url: base.appendingPathComponent("v1/steam/me"))
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            request.timeoutInterval = 15
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                errorMessage = "Folio couldn't verify your saved Steam session. Your sign-in is still stored."
                return
            }
            if http.statusCode == 401 {
                // Only discard credentials when the server explicitly rejects them.
                // A sleeping Render instance or temporary 5xx must not force another login.
                Self.deleteToken()
                profile = nil
                return
            }
            guard http.statusCode == 200 else {
                errorMessage = "Steam is temporarily unavailable. Your saved sign-in has been kept; try refreshing in a moment."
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

    nonisolated static func fetchStoreDetails(appID: Int) async throws -> SteamStoreGameDetails? {
        var components = URLComponents(string: "https://store.steampowered.com/api/appdetails")!
        components.queryItems = [
            URLQueryItem(name: "appids", value: String(appID)),
            URLQueryItem(name: "cc", value: "us"),
            URLQueryItem(name: "l", value: "en")
        ]
        guard let url = components.url else { throw SteamAPIError.requestFailed }
        var request = URLRequest(url: url)
        request.timeoutInterval = 18
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw SteamAPIError.requestFailed }
        let decoded = try JSONDecoder().decode([String: SteamStoreEnvelope].self, from: data)
        guard let entry = decoded[String(appID)], entry.success else { return nil }
        return entry.data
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

    func fetchGlobalAchievementPercentages(appID: Int) async throws -> [String: Double] {
        guard let base = apiBaseURL else { throw SteamAPIError.requestFailed }
        var request = URLRequest(url: base.appendingPathComponent("v1/steam/global-achievements/\(appID)"))
        request.timeoutInterval = 18
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw SteamAPIError.requestFailed }
        let decoded = try JSONDecoder().decode(SteamGlobalAchievementEnvelope.self, from: data)
        return Dictionary(decoded.achievementpercentages.achievements.map { ($0.name, $0.percent) }, uniquingKeysWith: { first, _ in first })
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
