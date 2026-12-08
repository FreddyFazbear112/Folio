import SwiftUI
import AuthenticationServices
import UIKit
import Security

// MARK: - Steam models and API

struct SteamOwnedGame: Decodable, Identifiable, Hashable {
    let appID: Int
    let name: String
    let playtimeForever: Int
    let imgIconURL: String?
    var id: Int { appID }
    var playtimeHours: Double { Double(playtimeForever) / 60.0 }
    enum CodingKeys: String, CodingKey { case appID = "appid", name, playtimeForever = "playtime_forever", imgIconURL = "img_icon_url" }
}
private struct SteamOwnedGamesEnvelope: Decodable {
    let response: Response
    struct Response: Decodable {
        let gameCount: Int?
        let games: [SteamOwnedGame]?
        enum CodingKeys: String, CodingKey { case gameCount = "game_count", games }
    }
}
struct SteamAchievement: Decodable, Identifiable {
    let apiName: String
    let achieved: Int
    let unlockTime: Int?
    let name: String?
    let description: String?
    let icon: String?
    let iconGray: String?
    var id: String { apiName }
    var isUnlocked: Bool { achieved == 1 }
    enum CodingKeys: String, CodingKey { case apiName = "apiname", achieved, unlockTime = "unlocktime", name, description, icon, iconGray = "icongray" }
}
private struct SteamAchievementsEnvelope: Decodable {
    let playerstats: PlayerStats
    struct PlayerStats: Decodable {
        let success: Bool
        let gameName: String?
        let achievements: [SteamAchievement]?
    }
}
struct SteamGameTag: Decodable {
    let description: String
}
struct SteamGameReleaseDate: Decodable {
    let comingSoon: Bool?
    let date: String?
    enum CodingKeys: String, CodingKey { case comingSoon = "coming_soon", date }
}
struct SteamGameDetails: Decodable {
    let name: String?
    let shortDescription: String?
    let detailedDescription: String?
    let developers: [String]?
    let publishers: [String]?
    let releaseDate: SteamGameReleaseDate?
    let genres: [SteamGameTag]?
    let categories: [SteamGameTag]?
    let headerImage: String?
    let background: String?
    let backgroundRaw: String?
    let website: String?
    enum CodingKeys: String, CodingKey {
        case name, developers, publishers, genres, categories, website
        case shortDescription = "short_description"
        case detailedDescription = "detailed_description"
        case releaseDate = "release_date"
        case headerImage = "header_image"
        case background, backgroundRaw = "background_raw"
    }
}
enum SteamAPIError: LocalizedError {
    case invalidURL, invalidResponse, privateProfile, noAchievements, loginCancelled
    case http(Int)
    var errorDescription: String? {
        switch self {
        case .invalidURL: return "Folio's Steam server address is missing or invalid."
        case .invalidResponse: return "Folio couldn't read the Steam response."
        case .privateProfile: return "Your Steam Game details are private. Set Game details to Public in Steam privacy settings, then sync again."
        case .noAchievements: return "Steam doesn't expose achievement data for this game."
        case .loginCancelled: return "Steam sign-in was cancelled."
        case .http(let code): return "Folio's Steam service returned error \(code)."
        }
    }
}
@MainActor
final class SteamOpenIDLogin: NSObject, ASWebAuthenticationPresentationContextProviding {
    static let shared = SteamOpenIDLogin()
    private var session: ASWebAuthenticationSession?
    func authenticate(startURL: URL) async throws -> (steamID: String, token: String) {
        try await withCheckedThrowingContinuation { continuation in
            let auth = ASWebAuthenticationSession(url: startURL, callbackURLScheme: "folio") { [weak self] callback, error in
                self?.session = nil
                if let error {
                    let nsError = error as NSError
                    if nsError.domain == ASWebAuthenticationSessionError.errorDomain &&
                       nsError.code == ASWebAuthenticationSessionError.Code.canceledLogin.rawValue {
                        continuation.resume(throwing: SteamAPIError.loginCancelled)
                    } else { continuation.resume(throwing: error) }
                    return
                }
                guard let callback, callback.host == "steam-auth",
                      let items = URLComponents(url: callback, resolvingAgainstBaseURL: false)?.queryItems,
                      let steamID = items.first(where: { $0.name == "steamID" })?.value,
                      let token = items.first(where: { $0.name == "token" })?.value,
                      steamID.count == 17, steamID.allSatisfy(\.isNumber), !token.isEmpty else {
                    continuation.resume(throwing: SteamAPIError.invalidResponse)
                    return
                }
                continuation.resume(returning: (steamID, token))
            }
            auth.presentationContextProvider = self
            auth.prefersEphemeralWebBrowserSession = false
            self.session = auth
            if !auth.start() {
                self.session = nil
                continuation.resume(throwing: SteamAPIError.invalidResponse)
            }
        }
    }
    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows).first(where: \.isKeyWindow) ?? UIWindow()
    }
}
enum SteamAPI {
    private static var baseURL: URL? {
        guard let raw = Bundle.main.object(forInfoDictionaryKey: "FOLIO_API_BASE_URL") as? String,
              let url = URL(string: raw), url.scheme == "https" else { return nil }
        return url
    }
    private static func endpoint(_ path: String) throws -> URL {
        guard let base = baseURL, var components = URLComponents(url: base, resolvingAgainstBaseURL: false) else {
            throw SteamAPIError.invalidURL
        }
        let rootPath = components.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        components.path = "/" + [rootPath, path].filter { !$0.isEmpty }.joined(separator: "/")
        guard let url = components.url else { throw SteamAPIError.invalidURL }
        return url
    }
    static func loginURL() throws -> URL { try endpoint("v1/steam/auth/start") }
    private static func request(_ path: String, steamToken: String) async throws -> Data {
        guard !steamToken.isEmpty else { throw SteamAPIError.invalidResponse }
        var request = URLRequest(url: try endpoint(path))
        request.timeoutInterval = 30
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("Bearer \(steamToken)", forHTTPHeaderField: "Authorization")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw SteamAPIError.invalidResponse }
        guard (200..<300).contains(http.statusCode) else {
            if http.statusCode == 403 { throw SteamAPIError.privateProfile }
            if let payload = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let message = payload["error"] as? String {
                throw NSError(domain: "FolioSteam", code: http.statusCode, userInfo: [NSLocalizedDescriptionKey: message])
            }
            throw SteamAPIError.http(http.statusCode)
        }
        return data
    }
    static func ownedGames(steamToken: String) async throws -> [SteamOwnedGame] {
        let data = try await request("v1/steam/games", steamToken: steamToken)
        let envelope = try JSONDecoder().decode(SteamOwnedGamesEnvelope.self, from: data)
        guard let games = envelope.response.games else { throw SteamAPIError.privateProfile }
        return games.sorted {
            if $0.playtimeForever == $1.playtimeForever { return $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
            return $0.playtimeForever > $1.playtimeForever
        }
    }
    static func achievements(steamToken: String, appID: Int) async throws -> [SteamAchievement] {
        let data = try await request("v1/steam/games/\(appID)/achievements", steamToken: steamToken)
        let envelope = try JSONDecoder().decode(SteamAchievementsEnvelope.self, from: data)
        guard envelope.playerstats.success else { throw SteamAPIError.noAchievements }
        return (envelope.playerstats.achievements ?? []).sorted {
            if $0.isUnlocked != $1.isUnlocked { return $0.isUnlocked && !$1.isUnlocked }
            return ($0.name ?? $0.apiName).localizedCaseInsensitiveCompare($1.name ?? $1.apiName) == .orderedAscending
        }
    }
    static func details(steamToken: String, appID: Int) async throws -> SteamGameDetails {
        let data = try await request("v1/steam/games/\(appID)/details", steamToken: steamToken)
        return try JSONDecoder().decode(SteamGameDetails.self, from: data)
    }
}

private enum SteamSessionVault {
    private static let service = Bundle.main.bundleIdentifier ?? "com.folio.app"
    private static let account = "steam-openid-session"

    static func load() -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func save(_ token: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        let data = Data(token.utf8)
        let status = SecItemUpdate(query as CFDictionary, [kSecValueData as String: data] as CFDictionary)
        if status == errSecItemNotFound {
            var insert = query
            insert[kSecValueData as String] = data
            SecItemAdd(insert as CFDictionary, nil)
        }
    }

    static func clear() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)
    }
}

// MARK: - Games tab

struct FolioGamesView: View {
        @State private var steamID = UserDefaults.standard.string(forKey: "folio.steam.id") ?? ""
    @State private var steamToken = SteamSessionVault.load() ?? ""
    @State private var games: [SteamOwnedGame] = []
    @State private var selectedGame: SteamOwnedGame?
    @State private var showingConnection = false
    @State private var loading = false
    @State private var errorMessage: String?
    @State private var searchText = ""

    private let ink = Color(red: 0.94, green: 0.90, blue: 0.82)
    private let gold = Color(red: 0.79, green: 0.62, blue: 0.39)

    private var filteredGames: [SteamOwnedGame] {
        guard !searchText.isEmpty else { return games }
        return games.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
    }
    private var totalHours: Double { games.reduce(0) { $0 + $1.playtimeHours } }

    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.055, green: 0.048, blue: 0.043).ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 22) {
                        header
                        if steamID.isEmpty {
                            connectPrompt
                        } else {
                            statsPanel
                            if let errorMessage {
                                Text(errorMessage)
                                    .font(.system(size: 12, design: .serif))
                                    .foregroundStyle(Color.orange.opacity(0.9))
                                    .padding(14)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 12))
                            }
                            if games.isEmpty && !loading {
                                emptyLibrary
                            } else {
                                VStack(alignment: .leading, spacing: 12) {
                                    HStack {
                                        Text("YOUR STEAM LIBRARY")
                                            .font(.system(size: 9, weight: .bold)).tracking(2)
                                            .foregroundStyle(ink.opacity(0.55))
                                        Spacer()
                                        Text("\(games.count) GAMES")
                                            .font(.system(size: 9, weight: .semibold, design: .monospaced))
                                            .foregroundStyle(gold)
                                    }
                                    HStack(spacing: 9) {
                                        Image(systemName: "magnifyingglass").foregroundStyle(ink.opacity(0.42))
                                        TextField("Search your Steam library", text: $searchText)
                                            .font(.system(size: 12, design: .serif))
                                            .foregroundStyle(ink)
                                            .textInputAutocapitalization(.never)
                                    }
                                    .padding(12)
                                    .background(.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 9))
                                    ForEach(filteredGames) { game in
                                        Button { withAnimation(.spring(response: 0.48, dampingFraction: 0.82)) { selectedGame = game } } label: {
                                            SteamGameRow(game: game)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 20)
                    .padding(.bottom, 32)
                }
                if loading {
                    ProgressView("Syncing Steam library…")
                        .tint(gold)
                        .foregroundStyle(ink)
                        .padding(22)
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showingConnection) {
                SteamConnectionSheet(
                    isConnected: !steamToken.isEmpty,
                    onConnect: { newID, newToken in
                        steamID = newID
                        steamToken = newToken
                        UserDefaults.standard.set(newID, forKey: "folio.steam.id")
                        SteamSessionVault.save(newToken)
                        errorMessage = nil
                        Task { await refreshLibrary() }
                    },
                    onDisconnect: {
                        steamID = ""
                        steamToken = ""
                        games = []
                        UserDefaults.standard.removeObject(forKey: "folio.steam.id")
                        SteamSessionVault.clear()
                    }
                )
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
            }
            .sheet(item: $selectedGame) { game in
                SteamGameDetailView(game: game, steamToken: steamToken)
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
            }
            .task {
                if !steamToken.isEmpty && games.isEmpty {
                    await refreshLibrary()
                }
            }
            .refreshable { await refreshLibrary() }
        }
        .preferredColorScheme(.dark)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("FOLIO / PLAY")
                    .font(.system(size: 9, weight: .bold)).tracking(2.5)
                    .foregroundStyle(gold)
                Spacer()
                Button { showingConnection = true } label: {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(ink)
                        .frame(width: 38, height: 38)
                        .background(.white.opacity(0.08), in: Circle())
                }
            }
            Text("Your games,\nyour achievements.")
                .font(.system(size: 32, design: .serif))
                .tracking(-0.7)
                .foregroundStyle(ink)
            Text("A quiet corner for your other kind of collection.")
                .font(.system(size: 13, design: .serif))
                .italic()
                .foregroundStyle(ink.opacity(0.58))
        }
    }

    private var connectPrompt: some View {
        VStack(alignment: .leading, spacing: 14) {
            Image(systemName: "gamecontroller.fill")
                .font(.system(size: 28, weight: .light)).foregroundStyle(gold)
            Text("Bring your Steam library into Folio")
                .font(.system(size: 22, design: .serif)).foregroundStyle(ink)
            Text("Connect your Steam profile to see your games, playtime and achievements—no API key required.")
                .font(.system(size: 13, design: .serif)).lineSpacing(4).foregroundStyle(ink.opacity(0.65))
            Button { showingConnection = true } label: {
                Label("Connect Steam", systemImage: "link")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color(red: 0.12, green: 0.09, blue: 0.06))
                    .frame(maxWidth: .infinity).frame(height: 46)
                    .background(LinearGradient(colors: [Color(red: 0.96, green: 0.78, blue: 0.54), gold], startPoint: .leading, endPoint: .trailing), in: Capsule())
            }
            Text("You'll sign in on Steam's official website. Folio never sees your Steam password.")
                .font(.system(size: 10, design: .serif)).foregroundStyle(ink.opacity(0.42))
        }
        .padding(20)
        .background(Color(red: 0.12, green: 0.095, blue: 0.075), in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(gold.opacity(0.22), lineWidth: 1))
    }

    private var statsPanel: some View {
        HStack(spacing: 0) {
            stat(value: "\(games.count)", label: "GAMES")
            Rectangle().fill(.white.opacity(0.12)).frame(width: 1, height: 34)
            stat(value: String(format: "%.0f", totalHours), label: "HOURS PLAYED")
            Rectangle().fill(.white.opacity(0.12)).frame(width: 1, height: 34)
            stat(value: "\(games.filter { $0.playtimeForever > 0 }.count)", label: "PLAYED")
        }
        .padding(.vertical, 16)
        .background(.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 13))
    }

    private func stat(value: String, label: String) -> some View {
        VStack(spacing: 5) {
            Text(value).font(.system(size: 21, design: .serif)).foregroundStyle(ink)
            Text(label).font(.system(size: 7, weight: .bold)).tracking(1).foregroundStyle(ink.opacity(0.48))
        }
        .frame(maxWidth: .infinity)
    }

    private var emptyLibrary: some View {
        VStack(spacing: 10) {
            Image(systemName: "books.vertical").font(.system(size: 26, weight: .ultraLight))
            Text("No games returned").font(.system(size: 19, design: .serif))
            Text("Check that your Steam profile and Game details are public.")
                .font(.system(size: 12, design: .serif)).foregroundStyle(ink.opacity(0.55))
                .multilineTextAlignment(.center)
        }
        .foregroundStyle(ink.opacity(0.75))
        .frame(maxWidth: .infinity).padding(.vertical, 40)
    }

    @MainActor
    private func refreshLibrary() async {
        guard !steamToken.isEmpty else { return }
        loading = true
        defer { loading = false }
        do {
            games = try await SteamAPI.ownedGames(steamToken: steamToken)
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

private struct SteamGameRow: View {
    let game: SteamOwnedGame
    private let ink = Color(red: 0.94, green: 0.90, blue: 0.82)
    var body: some View {
        HStack(spacing: 13) {
            AsyncImage(url: URL(string: "https://cdn.akamai.steamstatic.com/steam/apps/\(game.appID)/header.jpg")) { phase in
                if let image = phase.image { image.resizable().scaledToFill() }
                else { RoundedRectangle(cornerRadius: 7).fill(.white.opacity(0.07)).overlay(Image(systemName: "gamecontroller").foregroundStyle(.white.opacity(0.35))) }
            }
            .frame(width: 104, height: 58).clipShape(RoundedRectangle(cornerRadius: 7))
            VStack(alignment: .leading, spacing: 5) {
                Text(game.name).font(.system(size: 14, design: .serif)).foregroundStyle(ink).lineLimit(2)
                Text(String(format: "%.1f HOURS PLAYED", game.playtimeHours))
                    .font(.system(size: 8, weight: .semibold, design: .monospaced))
                    .tracking(0.7).foregroundStyle(ink.opacity(0.48))
            }
            Spacer(minLength: 4)
            Image(systemName: "chevron.right").font(.system(size: 10, weight: .semibold)).foregroundStyle(ink.opacity(0.35))
        }
        .padding(10)
        .background(.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 11))
    }
}

private struct SteamGameDetailView: View {
    let game: SteamOwnedGame
    let steamToken: String
    @Environment(\.dismiss) private var dismiss
    @State private var achievements: [SteamAchievement] = []
    @State private var details: SteamGameDetails?
    @State private var loading = true
    @State private var errorMessage: String?
    private let ink = Color(red: 0.94, green: 0.90, blue: 0.82)
    private let gold = Color(red: 0.79, green: 0.62, blue: 0.39)

    private var unlocked: Int { achievements.filter(\.isUnlocked).count }
    private var progress: Double { achievements.isEmpty ? 0 : Double(unlocked) / Double(achievements.count) }

    var body: some View {
        ZStack {
            Color(red: 0.055, green: 0.048, blue: 0.043).ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HStack {
                        Button { dismiss() } label: { Image(systemName: "chevron.down").foregroundStyle(gold).font(.system(size: 16, weight: .semibold)) }
                        Spacer()
                        Text("STEAM ACHIEVEMENTS").font(.system(size: 8, weight: .bold)).tracking(2).foregroundStyle(gold)
                    }
                    gameHero
                    Text(details?.name ?? game.name).font(.system(size: 28, design: .serif)).foregroundStyle(ink)
                    if let description = details?.shortDescription, !description.isEmpty {
                        Text(description.replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression))
                            .font(.system(size: 12, design: .serif)).lineSpacing(4).foregroundStyle(ink.opacity(0.72))
                    }
                    gameFacts
                    HStack(spacing: 6) {
                        Text("\(unlocked) / \(achievements.count) UNLOCKED")
                        Spacer()
                        Text("\(Int(progress * 100))%")
                    }
                    .font(.system(size: 9, weight: .bold, design: .monospaced)).tracking(1).foregroundStyle(gold)
                    ProgressView(value: progress).tint(gold)
                    if loading {
                        ProgressView("Loading achievements…").tint(gold).foregroundStyle(ink).frame(maxWidth: .infinity).padding(35)
                    } else if let errorMessage {
                        Text(errorMessage).font(.system(size: 13, design: .serif)).foregroundStyle(.orange).padding(.vertical, 20)
                    } else if achievements.isEmpty {
                        Text("No achievements are published for this game.")
                            .font(.system(size: 13, design: .serif)).foregroundStyle(ink.opacity(0.6))
                    } else {
                        ForEach(achievements) { achievement in
                            HStack(spacing: 12) {
                                AsyncImage(url: URL(string: achievement.isUnlocked ? (achievement.icon ?? "") : (achievement.iconGray ?? achievement.icon ?? ""))) { phase in
                                    if let image = phase.image { image.resizable().scaledToFit() }
                                    else { Image(systemName: achievement.isUnlocked ? "rosette" : "lock.fill").font(.system(size: 23)).foregroundStyle(achievement.isUnlocked ? gold : ink.opacity(0.25)) }
                                }
                                .frame(width: 48, height: 48)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(achievement.name ?? achievement.apiName).font(.system(size: 13, design: .serif)).foregroundStyle(ink)
                                    if let description = achievement.description, !description.isEmpty {
                                        Text(description).font(.system(size: 10, design: .serif)).foregroundStyle(ink.opacity(0.55)).lineLimit(2)
                                    }
                                }
                                Spacer(minLength: 4)
                                Image(systemName: achievement.isUnlocked ? "checkmark.seal.fill" : "lock")
                                    .foregroundStyle(achievement.isUnlocked ? gold : ink.opacity(0.24))
                            }
                            .padding(10)
                            .background(.white.opacity(achievement.isUnlocked ? 0.065 : 0.025), in: RoundedRectangle(cornerRadius: 10))
                        }
                    }
                }
                .padding(20)
            }
        }
        .preferredColorScheme(.dark)
        .task { await loadGameData() }
    }

    private var gameHero: some View {
        ZStack {
            AsyncImage(url: URL(string: details?.backgroundRaw ?? details?.background ?? details?.headerImage ?? "https://cdn.akamai.steamstatic.com/steam/apps/\(game.appID)/header.jpg")) { phase in
                if let image = phase.image { image.resizable().scaledToFill() }
                else { Color.white.opacity(0.06) }
            }
            .frame(height: 255).clipped()
            LinearGradient(colors: [.black.opacity(0.08), .black.opacity(0.58), .black.opacity(0.82)], startPoint: .top, endPoint: .bottom)
            VStack(spacing: 14) {
                Spacer()
                AsyncImage(url: URL(string: "https://cdn.cloudflare.steamstatic.com/steam/apps/\(game.appID)/logo.png")) { phase in
                    if let image = phase.image { image.resizable().scaledToFit() }
                    else { Text(details?.name ?? game.name).font(.system(size: 25, design: .serif)).foregroundStyle(.white).multilineTextAlignment(.center) }
                }
                .frame(maxWidth: 250).frame(height: 78)
                Text(String(format: "%.1f HOURS IN YOUR LIBRARY", game.playtimeHours))
                    .font(.system(size: 8, weight: .bold, design: .monospaced)).tracking(1.5).foregroundStyle(.white.opacity(0.78))
                Spacer()
            }.padding(18)
        }
        .frame(height: 255)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(.white.opacity(0.10), lineWidth: 1))
        .shadow(color: .black.opacity(0.35), radius: 18, y: 9)
        .transition(.opacity.combined(with: .scale(scale: 0.97)))
    }

    private var gameFacts: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let date = details?.releaseDate?.date, !date.isEmpty { fact("RELEASED", date) }
            if let developers = details?.developers, !developers.isEmpty { fact("DEVELOPER", developers.joined(separator: ", ")) }
            if let publishers = details?.publishers, !publishers.isEmpty { fact("PUBLISHER", publishers.joined(separator: ", ")) }
            if let genres = details?.genres, !genres.isEmpty { fact("GENRES", genres.map(\.description).joined(separator: " · ")) }
            if let categories = details?.categories, !categories.isEmpty { fact("FEATURES", categories.prefix(5).map(\.description).joined(separator: " · ")) }
        }
        .padding(13).frame(maxWidth: .infinity, alignment: .leading)
        .background(.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 11))
    }

    private func fact(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label).font(.system(size: 7, weight: .bold)).tracking(1.4).foregroundStyle(gold)
            Text(value).font(.system(size: 11, design: .serif)).foregroundStyle(ink.opacity(0.82))
        }
    }

    @MainActor
    private func loadGameData() async {
        loading = true
        async let achievementTask = SteamAPI.achievements(steamToken: steamToken, appID: game.appID)
        async let detailsTask = SteamAPI.details(steamToken: steamToken, appID: game.appID)
        do {
            achievements = try await achievementTask
            errorMessage = nil
        } catch { errorMessage = error.localizedDescription }
        do {
            let storeDetails = try await detailsTask
            withAnimation(.easeInOut(duration: 0.58)) { details = storeDetails }
        } catch { /* Some Steam titles have no public Store page. */ }
        loading = false
    }
}

private struct SteamConnectionSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var signingIn = false
    @State private var errorMessage: String?
    let isConnected: Bool
    let onConnect: (String, String) -> Void
    let onDisconnect: () -> Void
    private let ink = Color(red: 0.94, green: 0.90, blue: 0.82)
    private let gold = Color(red: 0.79, green: 0.62, blue: 0.39)

    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.055, green: 0.048, blue: 0.043).ignoresSafeArea()
                VStack(alignment: .leading, spacing: 16) {
                    Image(systemName: "gamecontroller.fill").font(.system(size: 30, weight: .light)).foregroundStyle(gold)
                    Text(isConnected ? "Steam is connected" : "Connect Steam")
                        .font(.system(size: 27, design: .serif)).foregroundStyle(ink)
                    Text("Sign in on Steam's official website. Folio receives your verified Steam account and loads your owned games, playtime, achievements and Store details. Your Steam password is never shared with Folio.")
                        .font(.system(size: 13, design: .serif)).lineSpacing(4).foregroundStyle(ink.opacity(0.66))
                    Button { Task { await beginSignIn() } } label: {
                        HStack(spacing: 10) {
                            if signingIn { ProgressView().tint(Color.black) }
                            else { Image(systemName: "gamecontroller.fill").font(.system(size: 18, weight: .bold)) }
                            Text(signingIn ? "Opening Steam…" : (isConnected ? "Reconnect with Steam" : "Sign in through Steam"))
                        }
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color(red: 0.12, green: 0.09, blue: 0.06))
                        .frame(maxWidth: .infinity).frame(height: 50)
                        .background(LinearGradient(colors: [Color(red: 0.96, green: 0.78, blue: 0.54), gold], startPoint: .leading, endPoint: .trailing), in: Capsule())
                    }.disabled(signingIn)
                    if let errorMessage {
                        Text(errorMessage).font(.system(size: 11, design: .serif)).foregroundStyle(.orange).fixedSize(horizontal: false, vertical: true)
                    }
                    if isConnected {
                        Button("Disconnect Steam", role: .destructive) {
                            onDisconnect()
                            dismiss()
                        }.font(.system(size: 12, design: .serif)).frame(maxWidth: .infinity)
                    }
                    Spacer(minLength: 0)
                }.padding(24)
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }.foregroundStyle(gold)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    @MainActor
    private func beginSignIn() async {
        signingIn = true
        errorMessage = nil
        defer { signingIn = false }
        do {
            let startURL = try SteamAPI.loginURL()
            let result = try await SteamOpenIDLogin.shared.authenticate(startURL: startURL)
            onConnect(result.steamID, result.token)
            dismiss()
        } catch {
            if let steamError = error as? SteamAPIError, case .loginCancelled = steamError {
                // User closed the Steam sign-in sheet.
            } else {
                errorMessage = error.localizedDescription
            }
        }
    }
}
// MARK: - Sticker book

struct FolioSticker: Identifiable {
    let id: String
    let title: String
    let symbol: String
    let caption: String
    let tint: Color
}

@MainActor
final class StickerBookStore: ObservableObject {
    static let shared = StickerBookStore()
    @Published private(set) var awards: [String: String] = [:]
    private let storageKey = "folio.sticker.awards.v1"

    private init() {
        awards = UserDefaults.standard.dictionary(forKey: storageKey) as? [String: String] ?? [:]
    }

    func award(for book: Book) {
        let bookKey = book.id.uuidString
        guard awards[bookKey] == nil else { return }

        let collection = Self.collection(for: book)
        let available = Self.catalog.filter { $0.id.hasPrefix(collection + ".") }
        guard !available.isEmpty else { return }

        // Each completed book earns a different sticker until the collection is complete.
        let ownedInCollection = Set(awards.values.filter { $0.hasPrefix(collection + ".") })
        let next = available.first(where: { !ownedInCollection.contains($0.id) })
            ?? available[ownedInCollection.count % available.count]

        awards[bookKey] = next.id
        UserDefaults.standard.set(awards, forKey: storageKey)
    }

    static func collection(for book: Book) -> String {
        let titleAndAuthor = "\(book.title) \(book.author)"
            .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
            .lowercased()
        let fnafTerms = [
            "five nights at freddy", "fnaf", "fazbear", "freddy",
            "fazbear frights", "tales from the pizzaplex",
            "the silver eyes", "the twisted ones", "the fourth closet",
            "survival logbook", "freddy files", "security breach",
            "into the pit", "the week before", "ultimate guide",
            "character encyclopedia", "scott cawthon", "kira breed-wrisley",
            "carly anne west", "elley cooper", "andrea waggener", "kelly parra"
        ]
        return fnafTerms.contains(where: { titleAndAuthor.contains($0) }) ? "fnaf" : "reader"
    }

    static let catalog: [FolioSticker] = [
        FolioSticker(id: "fnaf.freddy", title: "Freddy", symbol: "pawprint.fill", caption: "The bear takes the stage", tint: Color(red: 0.78, green: 0.48, blue: 0.27)),
        FolioSticker(id: "fnaf.bonnie", title: "Bonnie", symbol: "guitars.fill", caption: "A tune from the shadows", tint: Color(red: 0.47, green: 0.40, blue: 0.75)),
        FolioSticker(id: "fnaf.chica", title: "Chica", symbol: "bird.fill", caption: "Let's eat", tint: Color(red: 0.86, green: 0.70, blue: 0.31)),
        FolioSticker(id: "fnaf.foxy", title: "Foxy", symbol: "flame.fill", caption: "Out of the cove", tint: Color(red: 0.77, green: 0.32, blue: 0.23)),
        FolioSticker(id: "fnaf.golden", title: "Golden Freddy", symbol: "star.fill", caption: "A rare visitor", tint: Color(red: 0.88, green: 0.73, blue: 0.39)),
        FolioSticker(id: "reader.first", title: "First Chapter", symbol: "book.closed.fill", caption: "A story begins", tint: Color(red: 0.72, green: 0.56, blue: 0.39)),
        FolioSticker(id: "reader.page", title: "Page Turner", symbol: "bookmark.fill", caption: "One more chapter", tint: Color(red: 0.56, green: 0.65, blue: 0.54)),
        FolioSticker(id: "reader.finish", title: "The End", symbol: "sparkles", caption: "A story well read", tint: Color(red: 0.72, green: 0.59, blue: 0.76))
    ]
}

struct FolioStickerBookView: View {
    @EnvironmentObject private var library: LibraryStore
    @StateObject private var collection = StickerBookStore.shared
    private let ink = Color(red: 0.94, green: 0.90, blue: 0.82)
    private let gold = Color(red: 0.79, green: 0.62, blue: 0.39)

    private var unlockedIDs: Set<String> { Set(collection.awards.values) }
    private var fnafUnlocked: Int { unlockedIDs.filter { $0.hasPrefix("fnaf.") }.count }
    private var readerUnlocked: Int { unlockedIDs.filter { $0.hasPrefix("reader.") }.count }

    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.055, green: 0.048, blue: 0.043).ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 22) {
                        VStack(alignment: .leading, spacing: 7) {
                            Text("FOLIO / KEEPSAKES").font(.system(size: 9, weight: .bold)).tracking(2.5).foregroundStyle(gold)
                            Text("Your sticker book").font(.system(size: 32, design: .serif)).foregroundStyle(ink)
                            Text("Every finished book leaves a little something behind.")
                                .font(.system(size: 13, design: .serif)).italic().foregroundStyle(ink.opacity(0.56))
                        }
                        HStack(spacing: 0) {
                            summary(value: "\(unlockedIDs.count)", label: "STICKERS")
                            Rectangle().fill(.white.opacity(0.12)).frame(width: 1, height: 32)
                            summary(value: "\(collection.awards.count)", label: "BOOKS FINISHED")
                        }
                        .padding(.vertical, 15)
                        .background(.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 12))
                        stickerCollection(title: "Five Nights at Freddy's", subtitle: "Earned by finishing FNAF books", count: fnafUnlocked, prefix: "fnaf")
                        stickerCollection(title: "Reader's keepsakes", subtitle: "A little reward for every other story", count: readerUnlocked, prefix: "reader")
                        if collection.awards.isEmpty {
                            Text("Finish a book to earn your first sticker. FNAF books unlock their own special collection.")
                                .font(.system(size: 12, design: .serif)).foregroundStyle(ink.opacity(0.5))
                                .padding(16).frame(maxWidth: .infinity, alignment: .leading)
                                .background(.white.opacity(0.035), in: RoundedRectangle(cornerRadius: 12))
                        }
                    }
                    .padding(20).padding(.bottom, 30)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
        .preferredColorScheme(.dark)
    }

    private func summary(value: String, label: String) -> some View {
        VStack(spacing: 4) {
            Text(value).font(.system(size: 22, design: .serif)).foregroundStyle(ink)
            Text(label).font(.system(size: 7, weight: .bold)).tracking(1).foregroundStyle(ink.opacity(0.48))
        }
        .frame(maxWidth: .infinity)
    }

    private func stickerCollection(title: String, subtitle: String, count: Int, prefix: String) -> some View {
        let items = StickerBookStore.catalog.filter { $0.id.hasPrefix(prefix + ".") }
        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.system(size: 20, design: .serif)).foregroundStyle(ink)
                    Text(subtitle).font(.system(size: 10, design: .serif)).foregroundStyle(ink.opacity(0.48))
                }
                Spacer()
                Text("\(count)/\(items.count)").font(.system(size: 10, weight: .semibold, design: .monospaced)).foregroundStyle(gold)
            }
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                ForEach(items) { sticker in
                    let unlocked = unlockedIDs.contains(sticker.id)
                    VStack(spacing: 8) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 13)
                                .fill(unlocked ? sticker.tint.opacity(0.19) : .white.opacity(0.035))
                            RoundedRectangle(cornerRadius: 13)
                                .stroke(unlocked ? sticker.tint.opacity(0.58) : .white.opacity(0.08), style: StrokeStyle(lineWidth: 1, dash: unlocked ? [] : [3, 3]))
                            Image(systemName: unlocked ? sticker.symbol : "questionmark")
                                .font(.system(size: 25, weight: .medium))
                                .foregroundStyle(unlocked ? sticker.tint : ink.opacity(0.18))
                                .shadow(color: unlocked ? sticker.tint.opacity(0.3) : .clear, radius: 8)
                        }
                        .frame(height: 82)
                        Text(unlocked ? sticker.title : "Locked")
                            .font(.system(size: 10, weight: .medium, design: .serif))
                            .foregroundStyle(unlocked ? ink : ink.opacity(0.28))
                            .lineLimit(1)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
        .padding(15)
        .background(Color(red: 0.105, green: 0.085, blue: 0.068), in: RoundedRectangle(cornerRadius: 15))
        .overlay(RoundedRectangle(cornerRadius: 15).stroke(gold.opacity(0.13), lineWidth: 1))
    }
}


struct FolioStatsScreen: View {
    @EnvironmentObject private var library: LibraryStore
    private var finished: Int { library.books.filter { $0.status == .finished }.count }
    private var reading: Int { library.books.filter { $0.status == .reading }.count }
    private var queued: Int { library.books.filter { $0.status == .toRead }.count }
    private var pages: Int { library.books.reduce(0) { $0 + ($1.currentPage ?? 0) } }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 22) {
                VStack(alignment: .leading, spacing: 7) {
                    Text("FOLIO / READING JOURNAL").font(.system(size: 9, weight: .bold)).tracking(2.4).foregroundStyle(FolioPalette.gold)
                    Text("Your reading life").font(.system(size: 32, design: .serif)).foregroundStyle(FolioPalette.cream)
                    Text("A little look at the stories you've collected.").font(.system(size: 13, design: .serif)).italic().foregroundStyle(FolioPalette.muted)
                }
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    stat("Books in your library", value: "\(library.books.count)", icon: "books.vertical.fill")
                    stat("Books completed", value: "\(finished)", icon: "checkmark.seal.fill")
                    stat("Currently reading", value: "\(reading)", icon: "book.pages")
                    stat("On your TBR", value: "\(queued)", icon: "bookmark.fill")
                    stat("Pages recorded", value: "\(pages)", icon: "text.book.closed.fill")
                    stat("Favorite books", value: "\(library.favoriteBooks.count)", icon: "star.fill")
                }
                VStack(alignment: .leading, spacing: 10) {
                    Text("Reading progress").font(.system(size: 20, design: .serif)).foregroundStyle(FolioPalette.cream)
                    GeometryReader { proxy in
                        ZStack(alignment: .leading) {
                            Capsule().fill(.white.opacity(0.08))
                            Capsule().fill(FolioPalette.gold).frame(width: proxy.size.width * (library.books.isEmpty ? 0 : CGFloat(finished) / CGFloat(library.books.count)))
                        }
                    }.frame(height: 8)
                    Text(library.books.isEmpty ? "Add your first book to begin." : "\(Int((Double(finished) / Double(library.books.count) * 100).rounded()))% of your library completed")
                        .font(.system(size: 11)).foregroundStyle(FolioPalette.muted)
                }
                .padding(16).background(FolioPalette.card, in: RoundedRectangle(cornerRadius: 16))
            }
            .padding(18).padding(.bottom, 28)
        }
    }

    private func stat(_ title: String, value: String, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Image(systemName: icon).font(.system(size: 18)).foregroundStyle(FolioPalette.gold)
            Text(value).font(.system(size: 27, design: .serif)).foregroundStyle(FolioPalette.cream)
            Text(title).font(.system(size: 11)).foregroundStyle(FolioPalette.muted)
        }
        .frame(maxWidth: .infinity, minHeight: 112, alignment: .leading)
        .padding(14).background(FolioPalette.card, in: RoundedRectangle(cornerRadius: 15))
        .overlay(RoundedRectangle(cornerRadius: 15).strokeBorder(FolioPalette.border, lineWidth: 1))
    }
}
