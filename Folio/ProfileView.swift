import SwiftUI
import PhotosUI
import UIKit
import WebKit

struct ProfileView: View {
    @EnvironmentObject private var auth: AuthManager
    @AppStorage("folio.readerName") private var name = ""
    @AppStorage("folio.hasWelcomed") private var hasWelcomed = true
    @AppStorage("folio.readerBio") private var bio = ""
    @State private var photo: PhotosPickerItem?
    @State private var isSaving = false
    @State private var profileMessage: String?
    @State private var avatarNeedsUpload = false
    @AppStorage("folio.avatarURL") private var avatarURLString = ""
    @AppStorage("folio.avatarBase64") private var avatarBase64 = ""

    var body: some View {
        NavigationStack {
            ZStack {
                FolioAtmosphere(strength: 0.13)
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 25) {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("FOLIO · YOUR SPACE").font(.system(size: 9, weight: .semibold)).tracking(2).foregroundStyle(FolioPalette.gold)
                                Text("Your reading identity").font(.system(size: 29, design: .serif)).foregroundStyle(FolioPalette.cream)
                            }
                            Spacer()
                            Image(systemName: "sparkles").font(.system(size: 18, weight: .light)).foregroundStyle(FolioPalette.gold)
                        }
                        .foregroundStyle(FolioPalette.cream)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        VStack(spacing: 12) {
                            PhotosPicker(selection: $photo, matching: .images) {
                                Group {
                                    if let data = Data(base64Encoded: avatarBase64), let image = UIImage(data: data) {
                                        Image(uiImage: image).resizable().scaledToFill()
                                    } else if let url = auth.user?.photoURL ?? URL(string: avatarURLString) {
                                        AsyncImage(url: url) { image in image.resizable().scaledToFill() } placeholder: {
                                            Image(systemName: "person.crop.circle.fill").resizable().scaledToFit()
                                        }
                                    } else {
                                        Image(systemName: "person.crop.circle.fill").resizable().scaledToFit()
                                            .foregroundStyle(Color(red: 0.55, green: 0.52, blue: 0.44))
                                    }
                                }
                                .frame(width: 108, height: 108).clipShape(Circle()) .overlay(Circle().stroke(FolioPalette.gold.opacity(0.35), lineWidth: 1)).padding(5).background(Circle().fill(FolioPalette.cardElevated))
                            }
                            Text(name.isEmpty ? "Your reading profile" : name).font(.system(size: 27, design: .serif))
                            Text(auth.user?.email ?? "NOT SIGNED IN").font(.system(size: 10)).tracking(1.2).foregroundStyle(FolioPalette.muted)
                        }
                        .padding(.top, 4)

                        VStack(alignment: .leading, spacing: 14) {
                            Text("A LITTLE ABOUT YOU").font(.system(size: 10, weight: .semibold)).tracking(1.6).foregroundStyle(FolioPalette.gold).foregroundStyle(FolioPalette.gold)
                            TextField("Your name", text: $name).textFieldStyle(.roundedBorder)
                            TextField("A line or two about your reading life", text: $bio, axis: .vertical)
                                .lineLimit(2...4).textFieldStyle(.roundedBorder)
                        }
                         .padding(19).background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous)).folioGlassSurface(cornerRadius: 18).overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(FolioPalette.border, lineWidth: 1))

                        VStack(alignment: .leading, spacing: 14) {
                            Text("YOUR FOLIO")
                                .font(.system(size: 10, weight: .semibold)).tracking(1.6).foregroundStyle(FolioPalette.gold)
                            Button {
                                hasWelcomed = false
                            } label: {
                                HStack(spacing: 11) {
                                    Image(systemName: "book.pages").foregroundStyle(FolioPalette.gold)
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text("Replay the introduction").font(.system(size: 13, weight: .medium, design: .serif)).foregroundStyle(FolioPalette.cream)
                                        Text("Visit the Folio tutorial again").font(.system(size: 10, design: .serif)).foregroundStyle(FolioPalette.muted)
                                    }
                                    Spacer()
                                    Image(systemName: "arrow.counterclockwise").font(.system(size: 11)).foregroundStyle(FolioPalette.gold)
                                }
                                .padding(13).background(FolioPalette.cardElevated, in: RoundedRectangle(cornerRadius: 12))
                            }
                            .buttonStyle(.plain)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(19).background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous)).folioGlassSurface(cornerRadius: 18)
                        .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(FolioPalette.border, lineWidth: 1))

                        VStack(alignment: .leading, spacing: 14) {
                            Text("YOUR ACCOUNT").font(.system(size: 10, weight: .semibold)).tracking(1.6).foregroundStyle(FolioPalette.gold).foregroundStyle(FolioPalette.gold)
                            if let user = auth.user {
                                Label(user.isEmailVerified ? "Account connected" : "Google account connected", systemImage: "checkmark.seal")
                                    .font(.system(size: 13, design: .serif))
                                Button("Sign out", role: .destructive) { auth.signOut() }
                                    .font(.system(size: 13, weight: .medium))
                            } else {
                                Button(action: auth.signInWithGoogle) {
                                    HStack {
                                        Image(systemName: "g.circle.fill")
                                        Text("Continue with Google")
                                    }
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundStyle(Color.black)
                                    .frame(maxWidth: .infinity).padding(.vertical, 14)
                                    .background(FolioPalette.gold)
                                    .clipShape(Capsule())
                                }
                                Text(auth.isConfigured ? "Sign in to keep your reading identity with you." : "Connect Firebase to enable Google sign-in.")
                                    .font(.system(size: 11, design: .serif)).foregroundStyle(FolioPalette.muted)
                            }
                            Button {
                                Task { await saveProfile() }
                            } label: {
                                HStack {
                                    if isSaving { ProgressView() }
                                    Text("Save profile")
                                }
                                .frame(maxWidth: .infinity).padding(.vertical, 12)
                                 .background(FolioPalette.gold)
                                .foregroundStyle(Color(red: 0.12, green: 0.075, blue: 0.04))
                                .clipShape(Capsule())
                            }
                            .disabled(isSaving)
                            if let profileMessage { Text(profileMessage).font(.system(size: 11)).foregroundStyle(.secondary) }
                            if let error = auth.errorMessage {
                                Text(error).font(.system(size: 11)).foregroundStyle(.red)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                         .padding(19).background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous)).folioGlassSurface(cornerRadius: 18).overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(FolioPalette.border, lineWidth: 1))
                    }
                        SteamAccountSection()
                    .padding(.horizontal, 18)
                    .padding(.top, 16)
                    .padding(.bottom, 36)
                    .frame(maxWidth: 520)
                    .frame(maxWidth: .infinity)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .task(id: auth.user?.uid) { await loadProfile() }
            .onChange(of: photo) { _, item in
                Task {
                    guard let data = try? await item?.loadTransferable(type: Data.self),
                          let image = UIImage(data: data) else { return }
                    let scale = min(1, 1024 / max(image.size.width, image.size.height))
                    let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
                    let renderer = UIGraphicsImageRenderer(size: size)
                    let resized = renderer.image { _ in image.draw(in: CGRect(origin: .zero, size: size)) }
                    if let jpeg = resized.jpegData(compressionQuality: 0.72) {
                        avatarBase64 = jpeg.base64EncodedString()
                        avatarNeedsUpload = true
                    }
                }
            }
        }
    }

    @MainActor
    private func loadProfile() async {
        guard let user = auth.user else { return }
        do {
            if let profile = try await CommunityService().loadProfile(userID: user.uid) {
                if !profile.name.isEmpty { name = profile.name }
                bio = profile.bio
                if let url = profile.avatarURL, !url.isEmpty { avatarURLString = url }
            }
        } catch {
            profileMessage = "Your profile is saved on this device. Cloud sync is unavailable."
        }
    }

    @MainActor
    private func saveProfile() async {
        guard let user = auth.user else {
            profileMessage = "Saved on this device. Sign in to sync your profile."
            return
        }
        isSaving = true
        defer { isSaving = false }
        do {
            var cloudAvatarURL: String? = avatarURLString.isEmpty ? nil : avatarURLString
            if avatarNeedsUpload, let data = Data(base64Encoded: avatarBase64) {
                let url = try await CommunityService().uploadAvatar(data, userID: user.uid)
                cloudAvatarURL = url.absoluteString
                avatarURLString = url.absoluteString
                avatarNeedsUpload = false
            }
            try await CommunityService().saveProfile(name: name, bio: bio, avatarURL: cloudAvatarURL, userID: user.uid)
            profileMessage = "Your reader profile is saved."
        } catch {
            profileMessage = "Couldn't sync your profile. Please try again."
        }
    }
}


private struct SteamAccountSection: View {
    @StateObject private var steam = SteamAuthManager()

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("STEAM · GAME LIBRARY")
                .font(.system(size: 10, weight: .semibold)).tracking(1.6)
                .foregroundStyle(FolioPalette.gold)
            if let profile = steam.profile {
                HStack(spacing: 12) {
                    if let raw = profile.avatarfull, let url = URL(string: raw) {
                        AsyncImage(url: url) { image in
                            image.resizable().scaledToFill()
                        } placeholder: {
                            Image(systemName: "person.crop.circle.fill").resizable().scaledToFit()
                                .foregroundStyle(FolioPalette.muted)
                        }
                        .frame(width: 48, height: 48).clipShape(Circle())
                    } else {
                        Image(systemName: "person.crop.circle.fill")
                            .resizable().scaledToFit().frame(width: 48, height: 48)
                            .foregroundStyle(FolioPalette.muted)
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text(profile.personaname)
                            .font(.system(size: 16, weight: .semibold, design: .serif))
                            .foregroundStyle(FolioPalette.cream)
                        Text("Steam account connected")
                            .font(.system(size: 10)).foregroundStyle(FolioPalette.muted)
                    }
                    Spacer()
                    Image(systemName: "checkmark.seal.fill").foregroundStyle(FolioPalette.gold)
                }
                Button {
                    steam.signOut()
                } label: {
                    Text("Disconnect Steam")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.red)
                        .frame(maxWidth: .infinity).padding(.vertical, 11)
                        .background(FolioPalette.cardElevated, in: Capsule())
                }
                .buttonStyle(.plain)
            } else {
                Button {
                    steam.signIn()
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "gamecontroller.fill")
                        Text("Sign in through Steam")
                        Spacer()
                        Image(systemName: "arrow.up.right")
                    }
                    .font(.system(size: 14, weight: .semibold, design: .serif))
                    .foregroundStyle(Color.black)
                    .padding(.horizontal, 16).frame(maxWidth: .infinity).frame(height: 48)
                    .background(FolioPalette.gold, in: Capsule())
                }
                .buttonStyle(.plain)
                .disabled(steam.isLoading)
                Text("Secure sign-in opens Steam's official login page. Folio never asks for your Steam password.")
                    .font(.system(size: 11, design: .serif))
                    .foregroundStyle(FolioPalette.muted)
            }
            if steam.isLoading {
                HStack(spacing: 8) {
                    ProgressView().tint(FolioPalette.gold)
                    Text("Connecting your Steam account…")
                        .font(.system(size: 11, design: .serif)).foregroundStyle(FolioPalette.muted)
                }
            }
            if let error = steam.errorMessage {
                Text(error).font(.system(size: 11, design: .serif)).foregroundStyle(.red)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(19)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous)).folioGlassSurface(cornerRadius: 18)
        .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(FolioPalette.border, lineWidth: 1))
        .task { await steam.restoreSession() }
    }
}


// MARK: - Games

struct FolioGamesExperience: View {
    @StateObject private var steam = SteamAuthManager()
    @State private var games: [SteamGame] = []
    @State private var isLoadingGames = false
    @State private var libraryError: String?
    @State private var selectedGame: SteamGame?
    @State private var bouncingGameID: Int?
    @State private var appeared = false

    private var totalHours: Int { games.reduce(0) { $0 + $1.hoursPlayed } }

    var body: some View {
        ZStack {
            FolioAtmosphere(strength: 0.18)
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 22) {
                    HStack(alignment: .center) {
                        VStack(alignment: .leading, spacing: 5) {
                            Text("PLAYER TWO, PLAYER ONE — YOU")
                                .font(.system(size: 8, weight: .bold, design: .rounded)).tracking(1.7)
                                .foregroundStyle(FolioPalette.gold)
                            Text("Your games")
                                .font(.system(size: 34, weight: .regular, design: .serif))
                                .foregroundStyle(FolioPalette.cream)
                        }
                        Spacer()
                        Image(systemName: "gamecontroller.fill")
                            .font(.system(size: 25, weight: .medium))
                            .foregroundStyle(FolioPalette.gold)
                            .rotationEffect(.degrees(appeared ? -9 : 9))
                            .animation(.spring(response: 0.5, dampingFraction: 0.45).repeatForever(autoreverses: true), value: appeared)
                    }

                    if let profile = steam.profile {
                        HStack(spacing: 12) {
                            if let raw = profile.avatarfull, let url = URL(string: raw) {
                                AsyncImage(url: url) { image in image.resizable().scaledToFill() } placeholder: {
                                    Circle().fill(FolioPalette.cardElevated)
                                }
                                .frame(width: 48, height: 48).clipShape(Circle())
                            }
                            VStack(alignment: .leading, spacing: 3) {
                                Text(profile.personaname).font(.system(size: 16, weight: .bold, design: .rounded)).foregroundStyle(FolioPalette.cream)
                                Text("STEAM CONNECTED · READY PLAYER ONE")
                                    .font(.system(size: 8, weight: .bold, design: .rounded)).tracking(1)
                                    .foregroundStyle(FolioPalette.gold)
                            }
                            Spacer()
                            Button {
                                Task { await loadGames() }
                            } label: {
                                Image(systemName: "arrow.clockwise")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundStyle(FolioPalette.gold)
                                    .frame(width: 38, height: 38)
                                    .background(FolioPalette.cardElevated, in: Circle())
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(14)
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous)).folioGlassSurface(cornerRadius: 18)
                        .overlay(RoundedRectangle(cornerRadius: 18).stroke(FolioPalette.gold.opacity(0.22), lineWidth: 1))

                        HStack(spacing: 10) {
                            gameStat("\(games.count)", "GAMES", "square.grid.2x2.fill")
                            gameStat("\(totalHours)", "HOURS PLAYED", "clock.fill")
                            gameStat("\(games.filter { $0.playtimeForever > 0 }.count)", "PLAYED", "bolt.fill")
                        }

                        HStack {
                            Text("THE GAME VAULT").font(.system(size: 10, weight: .bold, design: .rounded)).tracking(1.7).foregroundStyle(FolioPalette.gold)
                            Spacer()
                            Text("\(games.count) TITLES").font(.system(size: 9, weight: .bold, design: .rounded)).foregroundStyle(FolioPalette.muted)
                        }

                        if isLoadingGames {
                            HStack(spacing: 10) {
                                ProgressView().tint(FolioPalette.gold)
                                Text("Summoning your game collection…").font(.system(size: 12, design: .serif)).foregroundStyle(FolioPalette.muted)
                            }.frame(maxWidth: .infinity).padding(.vertical, 40)
                        } else if let libraryError {
                            emptyState("wifi.exclamationmark", "The portal is being weird", libraryError, button: "Try again") {
                                Task { await loadGames() }
                            }
                        } else if games.isEmpty {
                            emptyState("gamecontroller", "Your vault is quiet", "No games came back from Steam. Make sure your game details are public, then refresh.", button: "Refresh library") {
                                Task { await loadGames() }
                            }
                        } else {
                            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 14) {
                                ForEach(Array(games.enumerated()), id: \.element.id) { index, game in
                                    Button {
                                        SoundEffects.softTap()
                                        withAnimation(.spring(response: 0.22, dampingFraction: 0.38)) { bouncingGameID = game.appid }
                                        Task {
                                            try? await Task.sleep(nanoseconds: 190_000_000)
                                            selectedGame = game
                                            bouncingGameID = nil
                                        }
                                    } label: {
                                        SteamGameCard(game: game)
                                            .scaleEffect(bouncingGameID == game.appid ? 1.075 : 1)
                                            .rotation3DEffect(.degrees(bouncingGameID == game.appid ? -7 : 0), axis: (x: 1, y: 0, z: 0))
                                            .rotationEffect(.degrees(index.isMultiple(of: 2) ? -0.8 : 0.8))
                                            .offset(y: index.isMultiple(of: 2) ? 0 : 5)
                                    }
                                    .buttonStyle(.plain)
                                    .transition(.scale(scale: 0.82).combined(with: .opacity))
                                }
                            }
                        }
                    } else {
                        VStack(spacing: 16) {
                            ZStack {
                                Circle().fill(FolioPalette.gold.opacity(0.10)).frame(width: 116, height: 116)
                                Circle().stroke(FolioPalette.gold.opacity(0.35), lineWidth: 1).frame(width: 96, height: 96)
                                Image(systemName: "gamecontroller.fill").font(.system(size: 42)).foregroundStyle(FolioPalette.gold)
                                    .symbolEffect(.bounce, value: appeared)
                            }
                            Text("Your next adventure starts here")
                                .font(.system(size: 23, design: .serif)).foregroundStyle(FolioPalette.cream)
                                .multilineTextAlignment(.center)
                            Text("Connect Steam and your library will burst into life here — playtime, game art and achievement progress included.")
                                .font(.system(size: 13, design: .serif)).foregroundStyle(FolioPalette.muted)
                                .multilineTextAlignment(.center)
                            Button {
                                steam.signIn()
                            } label: {
                                Label(steam.isLoading ? "Connecting…" : "Connect Steam", systemImage: "gamecontroller.fill")
                                    .font(.system(size: 14, weight: .bold, design: .rounded))
                                    .foregroundStyle(.black)
                                    .frame(maxWidth: .infinity).frame(height: 52)
                                    .background(LinearGradient(colors: [FolioPalette.gold, Color(red: 0.97, green: 0.82, blue: 0.58)], startPoint: .topLeading, endPoint: .bottomTrailing), in: Capsule())
                            }
                            .buttonStyle(.plain).disabled(steam.isLoading)
                            if let error = steam.errorMessage {
                                Text(error).font(.caption).foregroundStyle(.red).multilineTextAlignment(.center)
                            }
                        }
                        .padding(24)
                        .frame(maxWidth: .infinity)
                        .background(FolioPalette.card.opacity(0.92), in: RoundedRectangle(cornerRadius: 24))
                        .overlay(RoundedRectangle(cornerRadius: 24).stroke(FolioPalette.gold.opacity(0.20), lineWidth: 1))
                    }
                }
                .padding(.horizontal, 18).padding(.top, 14).padding(.bottom, 30)
                .frame(maxWidth: 560).frame(maxWidth: .infinity)
            }
        }
        .fullScreenCover(item: $selectedGame) { game in
            SteamGameDetailSheet(game: game, steam: steam)
        }
        .task {
            appeared = true
            await steam.restoreSession()
            if steam.profile != nil { await loadGames() }
        }
    }

    private func gameStat(_ value: String, _ label: String, _ icon: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon).font(.system(size: 15, weight: .bold)).foregroundStyle(FolioPalette.gold)
            Text(value).font(.system(size: 23, weight: .bold, design: .rounded)).foregroundStyle(FolioPalette.cream)
            Text(label).font(.system(size: 8, weight: .bold, design: .rounded)).tracking(0.7).foregroundStyle(FolioPalette.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading).padding(13)
        .background(FolioPalette.card, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(FolioPalette.border, lineWidth: 1))
    }

    private func emptyState(_ icon: String, _ title: String, _ message: String, button: String, action: @escaping () -> Void) -> some View {
        VStack(spacing: 10) {
            Image(systemName: icon).font(.system(size: 28)).foregroundStyle(FolioPalette.gold)
            Text(title).font(.system(size: 19, design: .serif)).foregroundStyle(FolioPalette.cream)
            Text(message).font(.system(size: 12, design: .serif)).foregroundStyle(FolioPalette.muted).multilineTextAlignment(.center)
            Button(button, action: action).font(.system(size: 12, weight: .bold, design: .rounded)).foregroundStyle(FolioPalette.gold).padding(.top, 4)
        }.frame(maxWidth: .infinity).padding(24).background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous)).folioGlassSurface(cornerRadius: 18)
    }

    @MainActor
    private func loadGames() async {
        isLoadingGames = true
        libraryError = nil
        defer { isLoadingGames = false }
        do {
            let loaded = try await steam.fetchLibrary()
            withAnimation(.spring(response: 0.48, dampingFraction: 0.78)) { games = loaded }
        } catch { libraryError = error.localizedDescription }
    }
}

private struct SteamGameCard: View {
    let game: SteamGame
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            AsyncImage(url: game.headerURL) { phase in
                if case .success(let image) = phase { image.resizable().scaledToFill() }
                else {
                    ZStack {
                        LinearGradient(colors: [FolioPalette.cardElevated, FolioPalette.walnut], startPoint: .topLeading, endPoint: .bottomTrailing)
                        Image(systemName: "gamecontroller.fill").font(.system(size: 27)).foregroundStyle(FolioPalette.gold.opacity(0.7))
                    }
                }
            }
            .frame(height: 92).frame(maxWidth: .infinity).clipped()
            .clipShape(RoundedRectangle(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 4) {
                Text(game.name).font(.system(size: 13, weight: .bold, design: .rounded)).foregroundStyle(FolioPalette.cream).lineLimit(2).multilineTextAlignment(.leading)
                HStack(spacing: 4) {
                    Image(systemName: "clock").font(.system(size: 9, weight: .bold))
                    Text(game.hoursPlayed == 0 ? "Not played yet" : "\(game.hoursPlayed) hrs played")
                        .font(.system(size: 10, weight: .medium, design: .rounded))
                }.foregroundStyle(FolioPalette.gold)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(9)
        .background(LinearGradient(colors: [FolioPalette.cardElevated, FolioPalette.card], startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 17))
        .overlay(RoundedRectangle(cornerRadius: 17).stroke(.white.opacity(0.09), lineWidth: 1))
        .shadow(color: .black.opacity(0.22), radius: 12, x: 0, y: 7)
    }
}

private struct SteamGameDetailSheet: View {
    let game: SteamGame
    let steam: SteamAuthManager
    @Environment(\.dismiss) private var dismiss
    @State private var details: SteamStoreGameDetails?
    @State private var isLoading = true
    @State private var error: String?
    @State private var showAchievements = false
    @State private var heroHasLanded = false
    @State private var selectedScreenshot: URL?

    private var logoURL: URL? {
        URL(string: "https://cdn.cloudflare.steamstatic.com/steam/apps/\(game.appid)/logo.png")
    }

    var body: some View {
        ZStack {
            FolioPalette.bg.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 22) {
                    hero
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 7) {
                            Text("YOUR GAME FILE").font(.system(size: 9, weight: .black, design: .rounded)).tracking(1.8)
                            Circle().fill(FolioPalette.gold).frame(width: 3, height: 3)
                            Text("STEAM LIBRARY").font(.system(size: 9, weight: .bold, design: .rounded)).tracking(1.2)
                        }.foregroundStyle(FolioPalette.gold)
                        Text(game.name)
                            .font(.system(size: 31, weight: .regular, design: .serif))
                            .foregroundStyle(FolioPalette.cream)
                        HStack(spacing: 16) {
                            Label("\(game.hoursPlayed) hrs played", systemImage: "clock.fill")
                            if let release = details?.releaseDate?.date, !release.isEmpty {
                                Label(release, systemImage: "calendar")
                            }
                        }
                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                        .foregroundStyle(FolioPalette.gold)
                    }
                    .padding(.horizontal, 20)

                    if isLoading {
                        HStack(spacing: 9) { ProgressView().tint(FolioPalette.gold); Text("Finding the world behind the cover…").font(.system(size: 12, design: .serif)).foregroundStyle(FolioPalette.muted) }
                            .padding(.horizontal, 20)
                    } else if let error {
                        Text(error).font(.system(size: 11, design: .serif)).foregroundStyle(FolioPalette.muted).padding(.horizontal, 20)
                    }

                    if let description = details?.displayDescription, !description.isEmpty {
                        VStack(alignment: .leading, spacing: 9) {
                            sectionEyebrow("ABOUT THIS GAME")
                            Text(description)
                                .font(.system(size: 14, weight: .regular, design: .serif))
                                .lineSpacing(5).foregroundStyle(FolioPalette.cream.opacity(0.88))
                        }.padding(.horizontal, 20)
                    }

                    HStack(spacing: 10) {
                        gameFact("PLAYTIME", "\(game.hoursPlayed) hours", "clock")
                        gameFact("APP ID", "\(game.appid)", "number")
                        gameFact("STATUS", game.playtimeForever > 0 ? "Played" : "Unplayed", "gamecontroller")
                    }.padding(.horizontal, 20)

                    if let developers = details?.developers, !developers.isEmpty {
                        metadataBlock("DEVELOPED BY", developers.joined(separator: "  ·  "))
                    }
                    if let publishers = details?.publishers, !publishers.isEmpty {
                        metadataBlock("PUBLISHED BY", publishers.joined(separator: "  ·  "))
                    }
                    if let genres = details?.genres, !genres.isEmpty {
                        metadataBlock("GENRES", genres.map(\.description).joined(separator: "  ·  "))
                    }
                    if let categories = details?.categories, !categories.isEmpty {
                        metadataBlock("FEATURES", categories.map(\.description).joined(separator: "  ·  "))
                    }
                    if let type = details?.type, !type.isEmpty {
                        metadataBlock("STEAM LISTING", type.capitalized)
                    }
                    if let score = details?.metacritic?.score {
                        metadataBlock("METACRITIC SCORE", "\(score) / 100")
                    }
                    if let platforms = details?.platforms {
                        let supported = [
                            platforms.windows == true ? "Windows" : nil,
                            platforms.mac == true ? "macOS" : nil,
                            platforms.linux == true ? "Linux" : nil
                        ].compactMap { $0 }
                        if !supported.isEmpty { metadataBlock("PLATFORMS", supported.joined(separator: "  ·  ")) }
                    }
                    if let total = details?.recommendations?.total {
                        metadataBlock("STEAM PLAYER REVIEWS", "\(total.formatted()) recommendations")
                    }
                    if let website = details?.website, !website.isEmpty {
                        metadataBlock("OFFICIAL WEBSITE", website)
                    }

                    if let shots = details?.screenshots, !shots.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                sectionEyebrow("POSTCARDS FROM THE GAME")
                                Spacer()
                                Text("\(shots.count) IMAGES").font(.system(size: 8, weight: .bold, design: .rounded)).foregroundStyle(FolioPalette.muted)
                            }.padding(.horizontal, 20)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 11) {
                                    ForEach(shots) { shot in
                                        Button { selectedScreenshot = shot.fullURL } label: {
                                            AsyncImage(url: shot.fullURL) { image in image.resizable().scaledToFill() } placeholder: {
                                                RoundedRectangle(cornerRadius: 13).fill(FolioPalette.cardElevated)
                                            }
                                            .frame(width: 258, height: 146).clipped().clipShape(RoundedRectangle(cornerRadius: 13))
                                        }.buttonStyle(.plain)
                                    }
                                }.padding(.horizontal, 20)
                            }
                        }
                    }

                    Button {
                        SoundEffects.softTap()
                        showAchievements = true
                    } label: {
                        HStack(spacing: 13) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 12).fill(FolioPalette.gold.opacity(0.16)).frame(width: 46, height: 46)
                                Image(systemName: "trophy.fill").font(.system(size: 19)).foregroundStyle(FolioPalette.gold)
                            }
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Achievement cabinet").font(.system(size: 16, weight: .semibold, design: .serif)).foregroundStyle(FolioPalette.cream)
                                Text("Open the full trophy room").font(.system(size: 10, design: .rounded)).foregroundStyle(FolioPalette.muted)
                            }
                            Spacer()
                            Image(systemName: "arrow.up.right").font(.system(size: 13, weight: .bold)).foregroundStyle(FolioPalette.gold)
                        }
                        .padding(14).background(FolioPalette.cardElevated, in: RoundedRectangle(cornerRadius: 17))
                        .overlay(RoundedRectangle(cornerRadius: 17).stroke(FolioPalette.gold.opacity(0.28), lineWidth: 1))
                    }
                    .buttonStyle(.plain).padding(.horizontal, 20).padding(.bottom, 30)
                }
                .padding(.bottom, 24)
            }
            VStack {
                HStack {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark").font(.system(size: 13, weight: .bold))
                            .foregroundStyle(.white).frame(width: 38, height: 38)
                            .background(.black.opacity(0.48), in: Circle())
                    }.buttonStyle(.plain)
                    Spacer()
                    Text("FOLIO / GAME PROFILE").font(.system(size: 8, weight: .black, design: .rounded)).tracking(1.5).foregroundStyle(.white.opacity(0.8))
                    Spacer()
                    Color.clear.frame(width: 38, height: 38)
                }.padding(.horizontal, 18).padding(.top, 8)
                Spacer()
            }
        }
        .statusBarHidden()
        .fullScreenCover(isPresented: $showAchievements) {
            SteamAchievementsPage(game: game, steam: steam)
        }
        .sheet(item: Binding(get: { selectedScreenshot.map(SteamScreenshotSelection.init(url:)) }, set: { selectedScreenshot = $0?.url })) { selection in
            ZStack {
                Color.black.ignoresSafeArea()
                AsyncImage(url: selection.url) { image in image.resizable().scaledToFit() } placeholder: { ProgressView().tint(.white) }
            }
            .presentationDetents([.large])
            .presentationDragIndicator(.hidden)
        }
        .task {
            do {
                details = try await SteamAuthManager.fetchStoreDetails(appID: game.appid)
            } catch {
                self.error = "Some game details couldn't be reached right now."
            }
            withAnimation(.spring(response: 0.62, dampingFraction: 0.72)) { heroHasLanded = true }
            isLoading = false
        }
    }

    private var hero: some View {
        GeometryReader { proxy in
            ZStack {
                AsyncImage(url: details?.backgroundURL ?? game.headerURL) { phase in
                    if case .success(let image) = phase {
                        image.resizable().scaledToFill().blur(radius: 13).scaleEffect(1.14)
                    } else {
                        LinearGradient(colors: [FolioPalette.walnut, FolioPalette.card], startPoint: .topLeading, endPoint: .bottomTrailing)
                    }
                }
                .frame(width: proxy.size.width, height: proxy.size.height).clipped()
                LinearGradient(colors: [.black.opacity(0.12), .black.opacity(0.45), FolioPalette.bg.opacity(0.98)], startPoint: .top, endPoint: .bottom)
                RadialGradient(colors: [FolioPalette.gold.opacity(0.17), .clear], center: .center, startRadius: 10, endRadius: 230)
                VStack(spacing: 12) {
                    Spacer(minLength: 44)
                    if let logoURL {
                        AsyncImage(url: logoURL) { phase in
                            if case .success(let image) = phase {
                                image.resizable().scaledToFit()
                            } else {
                                Text(game.name.uppercased()).font(.system(size: 29, weight: .black, design: .rounded)).tracking(-1).multilineTextAlignment(.center).foregroundStyle(.white)
                            }
                        }
                        .frame(maxWidth: 300, maxHeight: 116)
                        .shadow(color: .black.opacity(0.65), radius: 22, x: 0, y: 9)
                        .scaleEffect(heroHasLanded ? 1 : 0.48)
                        .opacity(heroHasLanded ? 1 : 0)
                        .rotation3DEffect(.degrees(heroHasLanded ? 0 : -18), axis: (x: 1, y: 0, z: 0))
                    }
                    Text("PRESS START TO EXPLORE")
                        .font(.system(size: 8, weight: .black, design: .rounded)).tracking(2.4)
                        .foregroundStyle(FolioPalette.gold.opacity(0.95))
                        .opacity(heroHasLanded ? 1 : 0)
                    Spacer(minLength: 24)
                }
                .padding(.horizontal, 24)
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
            .clipped()
        }
        .frame(height: 340)
        .ignoresSafeArea(edges: .top)
    }

    private func sectionEyebrow(_ title: String) -> some View {
        Text(title).font(.system(size: 9, weight: .black, design: .rounded)).tracking(1.7).foregroundStyle(FolioPalette.gold)
    }

    private func gameFact(_ label: String, _ value: String, _ icon: String) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Image(systemName: icon).font(.system(size: 13, weight: .bold)).foregroundStyle(FolioPalette.gold)
            Text(value).font(.system(size: 12, weight: .bold, design: .rounded)).foregroundStyle(FolioPalette.cream).lineLimit(1).minimumScaleFactor(0.7)
            Text(label).font(.system(size: 7, weight: .black, design: .rounded)).tracking(1).foregroundStyle(FolioPalette.muted)
        }.frame(maxWidth: .infinity, alignment: .leading).padding(12)
            .background(FolioPalette.card, in: RoundedRectangle(cornerRadius: 14))
    }

    private func metadataBlock(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            sectionEyebrow(title)
            Text(value).font(.system(size: 12, design: .serif)).foregroundStyle(FolioPalette.cream)
        }.padding(.horizontal, 20)
    }
}

private struct SteamScreenshotSelection: Identifiable {
    let url: URL
    var id: String { url.absoluteString }
}

private struct SteamAchievementsPage: View {
    let game: SteamGame
    let steam: SteamAuthManager
    @Environment(\.dismiss) private var dismiss
    @State private var achievements: [SteamAchievement] = []
    @State private var globalPercentages: [String: Double] = [:]
    @State private var isLoading = true
    @State private var error: String?
    @State private var appeared = false
    @State private var showUnlockedOnly = false
    @State private var selectedAchievement: SteamAchievement?
    @State private var revealDetails = false
    @State private var impactFlash = false
    @State private var showTutorial = false
    @State private var showDescription = false
    @Namespace private var trophyMotion

    private var unlocked: Int { achievements.filter { $0.achieved == 1 }.count }
    private var visibleAchievements: [SteamAchievement] { showUnlockedOnly ? achievements.filter { $0.achieved == 1 } : achievements }
    private var completion: CGFloat { achievements.isEmpty ? 0 : CGFloat(unlocked) / CGFloat(achievements.count) }

    var body: some View {
        ZStack {
            FolioPalette.bg.ignoresSafeArea()
            RadialGradient(colors: [FolioPalette.gold.opacity(0.20), .clear], center: .top, startRadius: 10, endRadius: 420).ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 22) {
                    header
                    gamePlinth
                    progressPanel
                    shelfHeading
                    if isLoading {
                        VStack(spacing: 14) {
                            ProgressView().tint(FolioPalette.gold).scaleEffect(1.3)
                            Text("THE CURATORS ARE POLISHING YOUR TROPHIES").font(.system(size: 9, weight: .black, design: .rounded)).tracking(1.4).foregroundStyle(FolioPalette.gold)
                        }.frame(maxWidth: .infinity).padding(.vertical, 55)
                    } else if let error {
                        VStack(spacing: 10) {
                            Image(systemName: "wifi.exclamationmark").font(.system(size: 28)).foregroundStyle(FolioPalette.gold)
                            Text("The trophy room is locked").font(.system(size: 19, design: .serif)).foregroundStyle(FolioPalette.cream)
                            Text(error).font(.system(size: 12, design: .serif)).foregroundStyle(FolioPalette.muted).multilineTextAlignment(.center)
                            Button("Try again") { Task { await loadAchievements() } }.foregroundStyle(FolioPalette.gold)
                        }.frame(maxWidth: .infinity).padding(25)
                    } else if achievements.isEmpty {
                        Text("This game has no public achievement data.").font(.system(size: 13, design: .serif)).foregroundStyle(FolioPalette.muted).padding(20)
                    } else {
                        trophyShelves
                        Text("TAP A TROPHY TO BRING IT INTO THE SPOTLIGHT")
                            .font(.system(size: 8, weight: .black, design: .rounded)).tracking(1.3)
                            .foregroundStyle(FolioPalette.muted).frame(maxWidth: .infinity).padding(.top, 3)
                    }
                    Text("YOUR COLLECTION · STEAM").font(.system(size: 8, weight: .bold, design: .rounded)).tracking(1.7)
                        .foregroundStyle(FolioPalette.muted).frame(maxWidth: .infinity).padding(.top, 8)
                }
                .padding(.horizontal, 18).padding(.top, 12).padding(.bottom, 38)
                .frame(maxWidth: 620).frame(maxWidth: .infinity)
            }
            if let selectedAchievement {
                achievementExperience(selectedAchievement)
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
                    .zIndex(10)
            }
            if impactFlash {
                FolioPalette.gold.opacity(0.22).ignoresSafeArea()
                    .allowsHitTesting(false)
                    .transition(.opacity)
                    .zIndex(11)
            }
        }
        .statusBarHidden()
        .task { await loadAchievements() }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 7) {
                    Image(systemName: "sparkles").symbolEffect(.pulse, options: .repeating)
                    Text("THE TROPHY GALLERY")
                }.font(.system(size: 9, weight: .black, design: .rounded)).tracking(2).foregroundStyle(FolioPalette.gold)
                Text("A room of your own").font(.system(size: 31, design: .serif)).foregroundStyle(FolioPalette.cream)
                Text("Every challenge. Every little victory.").font(.system(size: 11, design: .serif)).foregroundStyle(FolioPalette.muted)
            }
            Spacer()
            Button { dismiss() } label: {
                Image(systemName: "xmark").font(.system(size: 12, weight: .bold)).foregroundStyle(FolioPalette.cream)
                    .frame(width: 38, height: 38).background(.ultraThinMaterial, in: Circle())
                    .overlay(Circle().stroke(.white.opacity(0.12), lineWidth: 1))
            }.buttonStyle(.plain)
        }
    }

    private var gamePlinth: some View {
        ZStack(alignment: .bottomLeading) {
            AsyncImage(url: game.headerURL) { phase in
                if case .success(let image) = phase { image.resizable().scaledToFill().blur(radius: 3) }
                else { LinearGradient(colors: [FolioPalette.walnut, FolioPalette.card], startPoint: .topLeading, endPoint: .bottomTrailing) }
            }
            .frame(height: 116).clipped()
            LinearGradient(colors: [.clear, .black.opacity(0.82)], startPoint: .center, endPoint: .bottom)
            HStack(spacing: 12) {
                Image(systemName: "crown.fill").font(.system(size: 22)).foregroundStyle(FolioPalette.gold)
                    .shadow(color: FolioPalette.gold.opacity(0.8), radius: 12)
                VStack(alignment: .leading, spacing: 3) {
                    Text(game.name).font(.system(size: 16, weight: .bold, design: .serif)).foregroundStyle(.white).lineLimit(2)
                    Text("\(unlocked) OF \(achievements.count) TROPHIES CLAIMED")
                        .font(.system(size: 8, weight: .black, design: .rounded)).tracking(1.1).foregroundStyle(FolioPalette.gold)
                }
                Spacer()
            }.padding(15)
        }
        .frame(height: 116).clipShape(RoundedRectangle(cornerRadius: 19))
        .overlay(RoundedRectangle(cornerRadius: 19).stroke(FolioPalette.gold.opacity(0.28), lineWidth: 1))
        .shadow(color: FolioPalette.gold.opacity(0.10), radius: 20, x: 0, y: 8)
    }

    private var progressPanel: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text("\(Int(completion * 100))%").font(.system(size: 34, weight: .bold, design: .rounded)).foregroundStyle(FolioPalette.cream)
                Spacer()
                Text("\(unlocked) / \(achievements.count) UNLOCKED").font(.system(size: 8, weight: .black, design: .rounded)).tracking(1).foregroundStyle(FolioPalette.gold)
            }
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(FolioPalette.cardElevated)
                    Capsule().fill(LinearGradient(colors: [FolioPalette.gold, Color(red: 1, green: 0.91, blue: 0.69), .white], startPoint: .leading, endPoint: .trailing))
                        .frame(width: proxy.size.width * (appeared ? completion : 0))
                        .shadow(color: FolioPalette.gold.opacity(0.7), radius: 7)
                }
            }.frame(height: 8)
            HStack {
                Text("THE COLLECTION").font(.system(size: 8, weight: .black, design: .rounded)).tracking(1.2).foregroundStyle(FolioPalette.muted)
                Spacer()
                Button(showUnlockedOnly ? "Show every trophy" : "Only unlocked") {
                    withAnimation(.spring(response: 0.5, dampingFraction: 0.72)) { showUnlockedOnly.toggle() }
                }.font(.system(size: 9, weight: .bold, design: .rounded)).foregroundStyle(FolioPalette.gold)
            }
        }
        .padding(16).background(FolioPalette.card.opacity(0.96), in: RoundedRectangle(cornerRadius: 17))
        .overlay(RoundedRectangle(cornerRadius: 17).stroke(FolioPalette.gold.opacity(0.17), lineWidth: 1))
    }

    private var shelfHeading: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text("THE TROPHY SHELVES").font(.system(size: 9, weight: .black, design: .rounded)).tracking(1.7).foregroundStyle(FolioPalette.gold)
                Text("Choose one to inspect").font(.system(size: 11, design: .serif)).foregroundStyle(FolioPalette.muted)
            }
            Spacer()
            Image(systemName: "sparkles").foregroundStyle(FolioPalette.gold)
        }
    }

    private var trophyShelves: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 15) {
            ForEach(Array(visibleAchievements.enumerated()), id: \.element.id) { index, item in
                trophyButton(item, index: index)
            }
        }
        .padding(.vertical, 7)
    }

    private func trophyButton(_ item: SteamAchievement, index: Int) -> some View {
        let isUnlocked = item.achieved == 1
        return Button {
            SoundEffects.softTap()
            revealDetails = false
            showDescription = false
            showTutorial = false
            withAnimation(.spring(response: 0.62, dampingFraction: 0.72)) { selectedAchievement = item }
        } label: {
            VStack(spacing: 5) {
                ZStack {
                    RoundedRectangle(cornerRadius: 17)
                        .fill(LinearGradient(colors: [FolioPalette.cardElevated, FolioPalette.walnut.opacity(0.75)], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 88, height: 88)
                    RoundedRectangle(cornerRadius: 17)
                        .stroke(FolioPalette.gold.opacity(isUnlocked ? 0.48 : 0.14), lineWidth: 1)
                        .frame(width: 88, height: 88)
                    Circle().fill(isUnlocked ? FolioPalette.gold.opacity(0.13) : Color.black.opacity(0.18))
                        .frame(width: 68, height: 68)
                    achievementIcon(item, size: 59)
                        .matchedGeometryEffect(id: "selected-trophy-\(item.id)", in: trophyMotion)
                        .shadow(color: isUnlocked ? FolioPalette.gold.opacity(0.42) : .clear, radius: 11, y: 3)
                    Image(systemName: isUnlocked ? "checkmark.seal.fill" : "lock.fill")
                        .font(.system(size: 11, weight: .black)).foregroundStyle(.white)
                        .padding(5).background(FolioPalette.bg.opacity(0.94), in: Circle())
                        .overlay(Circle().stroke(FolioPalette.gold.opacity(0.4), lineWidth: 0.7))
                        .offset(x: 34, y: 34)
                }
                .scaleEffect(appeared ? 1 : 0.45)
                .rotation3DEffect(.degrees(appeared ? 0 : 35), axis: (x: 1, y: 0, z: 0))
                .animation(.spring(response: 0.48, dampingFraction: 0.56).delay(Double(min(index, 20)) * 0.025), value: appeared)
                Text(item.name ?? item.apiname)
                    .font(.system(size: 9, weight: .bold, design: .rounded))
                    .foregroundStyle(FolioPalette.cream).lineLimit(2).multilineTextAlignment(.center).frame(height: 25)
                Rectangle().fill(LinearGradient(colors: [Color.clear, FolioPalette.gold.opacity(isUnlocked ? 0.8 : 0.2), Color.clear], startPoint: .leading, endPoint: .trailing)).frame(height: 2)
                RoundedRectangle(cornerRadius: 3)
                    .fill(LinearGradient(colors: [Color(red: 0.38, green: 0.23, blue: 0.13), Color(red: 0.17, green: 0.10, blue: 0.07), Color(red: 0.38, green: 0.23, blue: 0.13)], startPoint: .top, endPoint: .bottom))
                    .frame(height: 8).shadow(color: .black.opacity(0.45), radius: 5, y: 5)
            }
            .padding(.horizontal, 3).contentShape(Rectangle())
            .opacity(selectedAchievement?.id == item.id ? 0 : 1)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(item.name ?? item.apiname), \(isUnlocked ? "unlocked" : "locked")")
    }

    private func revealAchievement(_ item: SteamAchievement) {
        guard !revealDetails else { return }
        SoundEffects.softTap()
        withAnimation(.spring(response: 0.82, dampingFraction: 0.68, blendDuration: 0.18)) {
            revealDetails = true
        }
        Task {
            try? await Task.sleep(nanoseconds: 720_000_000)
            withAnimation(.easeOut(duration: 0.18)) {
                impactFlash = true
                showDescription = true
            }
            SoundEffects.softTap()
            try? await Task.sleep(nanoseconds: 220_000_000)
            withAnimation(.easeOut(duration: 0.5)) { impactFlash = false }
        }
    }

    private func achievementExperience(_ item: SteamAchievement) -> some View {
        GeometryReader { geometry in
            ZStack {
                FolioPalette.bg.ignoresSafeArea()
                RadialGradient(
                    colors: [FolioPalette.gold.opacity(0.27), FolioPalette.walnut.opacity(0.16), .clear],
                    center: UnitPoint(x: 0.5, y: 0.28), startRadius: 8, endRadius: 430
                ).ignoresSafeArea()
                LinearGradient(colors: [.clear, FolioPalette.bg.opacity(0.45), FolioPalette.bg],
                               startPoint: .top, endPoint: .bottom).ignoresSafeArea()

                VStack(spacing: 0) {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("FOLIO  /  THE ACHIEVEMENT ARCHIVE")
                                .font(.system(size: 8, weight: .black, design: .rounded))
                                .tracking(1.5).foregroundStyle(FolioPalette.gold)
                            Text(game.name).font(.system(size: 12, design: .serif))
                                .foregroundStyle(FolioPalette.muted).lineLimit(1)
                        }
                        Spacer()
                        Button {
                            withAnimation(.spring(response: 0.55, dampingFraction: 0.78)) {
                                selectedAchievement = nil
                                revealDetails = false
                                showDescription = false
                                impactFlash = false
                            }
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(FolioPalette.cream)
                                .frame(width: 38, height: 38)
                                .background(.ultraThinMaterial, in: Circle())
                                .overlay(Circle().stroke(.white.opacity(0.16), lineWidth: 1))
                        }.buttonStyle(.plain)
                    }
                    .padding(.horizontal, 20).padding(.top, 12).padding(.bottom, 6)

                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 16) {
                            ZStack {
                                Circle()
                                    .fill(RadialGradient(colors: [FolioPalette.gold.opacity(0.23), FolioPalette.gold.opacity(0.035), .clear],
                                                         center: .center, startRadius: 4, endRadius: 155))
                                    .frame(width: 310, height: 310)
                                    .scaleEffect(revealDetails ? 0.82 : 1)
                                Circle().stroke(FolioPalette.gold.opacity(0.16), lineWidth: 1)
                                    .frame(width: 276, height: 276)
                                Circle().trim(from: 0.04, to: 0.94)
                                    .stroke(AngularGradient(colors: [.clear, FolioPalette.gold, .white.opacity(0.9), FolioPalette.gold.opacity(0.12), .clear], center: .center),
                                            style: StrokeStyle(lineWidth: 2, lineCap: .round))
                                    .frame(width: 244, height: 244)
                                    .rotationEffect(.degrees(revealDetails ? 235 : -35))
                                    .animation(.linear(duration: 7).repeatForever(autoreverses: false), value: revealDetails)
                                Circle().trim(from: 0.12, to: 0.78)
                                    .stroke(FolioPalette.gold.opacity(0.38), style: StrokeStyle(lineWidth: 1, dash: [2, 7]))
                                    .frame(width: 212, height: 212)
                                    .rotationEffect(.degrees(revealDetails ? -170 : 20))
                                    .animation(.linear(duration: 11).repeatForever(autoreverses: false), value: revealDetails)

                                // Layered brass medallion gives the real Steam artwork a physical trophy mount.
                                Circle().fill(LinearGradient(colors: [Color(red: 0.64, green: 0.43, blue: 0.19), Color(red: 0.18, green: 0.12, blue: 0.07), Color(red: 0.79, green: 0.62, blue: 0.34)],
                                                              startPoint: .topLeading, endPoint: .bottomTrailing))
                                    .frame(width: 174, height: 174)
                                    .shadow(color: FolioPalette.gold.opacity(0.42), radius: 25, y: 10)
                                Circle().stroke(LinearGradient(colors: [.white.opacity(0.8), FolioPalette.gold, .black.opacity(0.6)],
                                                               startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 2)
                                    .frame(width: 162, height: 162)
                                Circle().fill(FolioPalette.card).frame(width: 146, height: 146)
                                achievementIcon(item, size: 126)
                                    .padding(5)
                                    .background(FolioPalette.cardElevated, in: RoundedRectangle(cornerRadius: 20))
                                    .overlay(RoundedRectangle(cornerRadius: 20).stroke(FolioPalette.gold.opacity(0.7), lineWidth: 1))
                                    .shadow(color: FolioPalette.gold.opacity(item.achieved == 1 ? 0.48 : 0.16), radius: 22, y: 8)
                                    .overlay(alignment: .bottomTrailing) {
                                        Image(systemName: item.achieved == 1 ? "checkmark.seal.fill" : "lock.fill")
                                            .font(.system(size: 13, weight: .black)).foregroundStyle(.white)
                                            .padding(8).background(FolioPalette.cardElevated, in: Circle())
                                            .overlay(Circle().stroke(FolioPalette.gold, lineWidth: 1))
                                            .offset(x: 7, y: 7)
                                    }
                                    .scaleEffect(revealDetails ? 0.82 : 1)
                                    .offset(y: revealDetails ? -geometry.size.height * 0.075 : 0)
                                    .rotation3DEffect(.degrees(revealDetails ? 0 : -9), axis: (x: 1, y: 0, z: 0))
                                    .matchedGeometryEffect(id: "selected-trophy-\(item.id)", in: trophyMotion)
                                    .shadow(color: FolioPalette.gold.opacity(revealDetails ? 0.22 : 0.52), radius: revealDetails ? 14 : 32, y: 13)
                                    .zIndex(3)

                                ForEach(0..<12, id: \.self) { index in
                                    Circle().fill(FolioPalette.gold.opacity(revealDetails ? 0 : 0.8))
                                        .frame(width: index.isMultiple(of: 3) ? 5 : 2.5, height: index.isMultiple(of: 3) ? 5 : 2.5)
                                        .offset(x: CGFloat(cos(Double(index) * .pi / 6)) * 139,
                                                y: CGFloat(sin(Double(index) * .pi / 6)) * 139)
                                        .blur(radius: 0.5)
                                }

                                // The bright ring is the impact point of the trophy's reveal.
                                Circle().stroke(.white.opacity(0.9), lineWidth: 2)
                                    .frame(width: 178, height: 178)
                                    .scaleEffect(impactFlash ? 1.95 : 0.55)
                                    .opacity(impactFlash ? 1 : 0)
                                    .animation(.easeOut(duration: 0.48), value: impactFlash)
                                    .allowsHitTesting(false)
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: revealDetails ? 252 : min(geometry.size.height * 0.42, 330))
                            .clipped()
                            .animation(.spring(response: 0.88, dampingFraction: 0.62, blendDuration: 0.18), value: revealDetails)
                            .padding(.top, 4)

                            Button { revealAchievement(item) } label: {
                                VStack(spacing: 9) {
                                    Text(item.name ?? item.apiname)
                                        .font(.system(size: revealDetails ? 27 : 23, weight: .regular, design: .serif))
                                        .foregroundStyle(FolioPalette.cream).multilineTextAlignment(.center)
                                        .lineLimit(3).minimumScaleFactor(0.76)
                                    HStack(spacing: 7) {
                                        Image(systemName: item.achieved == 1 ? "checkmark.seal.fill" : "lock.fill")
                                        Text(item.achieved == 1 ? "UNLOCKED ON YOUR STEAM ACCOUNT" : "STILL LOCKED · READY WHEN YOU ARE")
                                    }
                                    .font(.system(size: 8, weight: .black, design: .rounded))
                                    .tracking(1).foregroundStyle(FolioPalette.gold)
                                    if !revealDetails {
                                        Text("TAP THE MEDALLION OR ITS NAME")
                                            .font(.system(size: 8, weight: .black, design: .rounded))
                                            .tracking(1.5).foregroundStyle(FolioPalette.muted).padding(.top, 3)
                                    }
                                }
                                .padding(.horizontal, 18).padding(.vertical, 17)
                                .frame(maxWidth: .infinity)
                                .background {
                                    RoundedRectangle(cornerRadius: 20)
                                        .fill(LinearGradient(colors: [FolioPalette.cardElevated, FolioPalette.card], startPoint: .topLeading, endPoint: .bottomTrailing))
                                    RoundedRectangle(cornerRadius: 20)
                                        .stroke(LinearGradient(colors: [FolioPalette.gold.opacity(revealDetails ? 0.62 : 0.25), .white.opacity(0.06), FolioPalette.gold.opacity(0.12)],
                                                               startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1)
                                }
                                .shadow(color: FolioPalette.gold.opacity(0.10), radius: 22, y: 9)
                            }
                            .buttonStyle(.plain).disabled(revealDetails)

                            if showDescription {
                                VStack(alignment: .leading, spacing: 14) {
                                    HStack(spacing: 9) {
                                        Image(systemName: "text.alignleft").foregroundStyle(FolioPalette.gold)
                                        Text("THE STORY BEHIND THE TROPHY")
                                            .font(.system(size: 8, weight: .black, design: .rounded))
                                            .tracking(1.4).foregroundStyle(FolioPalette.gold)
                                        Spacer()
                                        Text("STEAM DATA").font(.system(size: 7, weight: .black, design: .rounded))
                                            .tracking(0.8).foregroundStyle(FolioPalette.muted)
                                    }
                                    HStack(alignment: .top, spacing: 13) {
                                        achievementIcon(item, size: 56)
                                            .shadow(color: FolioPalette.gold.opacity(0.22), radius: 10)
                                        Text(item.description?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
                                             ? item.description! : "Steam has not supplied a description for this achievement.")
                                            .font(.system(size: 14, design: .serif)).lineSpacing(5)
                                            .foregroundStyle(FolioPalette.cream.opacity(0.94))
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                    }
                                    Rectangle().fill(LinearGradient(colors: [.clear, FolioPalette.gold.opacity(0.55), .clear],
                                                                    startPoint: .leading, endPoint: .trailing)).frame(height: 1)
                                    HStack(spacing: 8) {
                                        Image(systemName: item.achieved == 1 ? "checkmark.seal.fill" : "lock.fill").foregroundStyle(FolioPalette.gold)
                                        Text(item.achieved == 1 ? "This achievement is recorded as unlocked on Steam." : "This achievement is not yet recorded as unlocked on Steam.")
                                            .font(.system(size: 10, design: .serif)).foregroundStyle(FolioPalette.muted)
                                    }
                                }
                                .padding(17).background(FolioPalette.card, in: RoundedRectangle(cornerRadius: 20))
                                .overlay(RoundedRectangle(cornerRadius: 20).stroke(FolioPalette.gold.opacity(0.32), lineWidth: 1))
                                .shadow(color: FolioPalette.gold.opacity(0.07), radius: 20, y: 8)
                                .transition(.asymmetric(insertion: .move(edge: .top).combined(with: .opacity), removal: .opacity))

                                achievementStats(item)
                                    .transition(.move(edge: .bottom).combined(with: .opacity))
                                tutorialPanel(item)
                                    .transition(.move(edge: .bottom).combined(with: .opacity))
                            }
                        }
                        .padding(.horizontal, 18).padding(.top, 7).padding(.bottom, 36)
                    }
                }
            }
        }
    }

    private func achievementIcon(_ item: SteamAchievement, size: CGFloat) -> some View {
        let raw = item.achieved == 1 ? item.icon : (item.iconGray ?? item.icon)
        let secureURL: URL? = {
            guard let raw, var components = URLComponents(string: raw) else { return nil }
            if components.scheme?.lowercased() == "http" { components.scheme = "https" }
            return components.url
        }()
        return Group {
            if let url = secureURL {
                AsyncImage(url: url, transaction: Transaction(animation: .easeInOut(duration: 0.2))) { phase in
                    switch phase {
                    case .success(let image):
                        image.resizable().interpolation(.high).scaledToFit()
                    case .failure:
                        Image(systemName: "trophy.fill").resizable().scaledToFit()
                            .foregroundStyle(FolioPalette.gold.opacity(0.82)).padding(size * 0.18)
                    case .empty:
                        ZStack {
                            RoundedRectangle(cornerRadius: 12).fill(FolioPalette.cardElevated)
                            ProgressView().tint(FolioPalette.gold).scaleEffect(0.8)
                        }
                    @unknown default:
                        Image(systemName: "trophy.fill").resizable().scaledToFit()
                            .foregroundStyle(FolioPalette.gold).padding(size * 0.18)
                    }
                }
            } else {
                Image(systemName: "trophy.fill").resizable().scaledToFit()
                    .foregroundStyle(FolioPalette.gold).padding(size * 0.18)
            }
        }
        .frame(width: size, height: size)
        .background(FolioPalette.cardElevated.opacity(0.45), in: RoundedRectangle(cornerRadius: 12))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func achievementStats(_ item: SteamAchievement) -> some View {
        let percent = globalPercentages[item.apiname]
        let rarity: String = {
            guard let percent else { return "Unknown" }
            if percent < 1 { return "Ultra rare" }
            if percent < 5 { return "Very rare" }
            if percent < 15 { return "Rare" }
            if percent < 35 { return "Uncommon" }
            return "Common"
        }()
        let difficulty: String = {
            guard let percent else { return "Not rated" }
            if percent < 1 { return "Extreme" }
            if percent < 5 { return "Very hard" }
            if percent < 15 { return "Hard" }
            if percent < 35 { return "Moderate" }
            return "Accessible"
        }()
        return VStack(alignment: .leading, spacing: 13) {
            if let profile = steam.profile {
                HStack(spacing: 11) {
                    if let raw = profile.avatarfull, let url = URL(string: raw) {
                        AsyncImage(url: url) { image in image.resizable().scaledToFill() }
                            placeholder: { Circle().fill(FolioPalette.cardElevated) }
                            .frame(width: 38, height: 38).clipShape(Circle())
                    } else {
                        Image(systemName: "person.crop.circle.fill").font(.system(size: 34)).foregroundStyle(FolioPalette.gold)
                    }
                    VStack(alignment: .leading, spacing: 3) {
                        Text(profile.personaname).font(.system(size: 13, weight: .semibold, design: .serif)).foregroundStyle(FolioPalette.cream)
                        Text("THIS IS THE STEAM ACCOUNT THIS PROGRESS BELONGS TO").font(.system(size: 7, weight: .bold, design: .rounded)).tracking(0.5).foregroundStyle(FolioPalette.muted)
                    }
                    Spacer(minLength: 0)
                }
                .padding(11).background(FolioPalette.cardElevated, in: RoundedRectangle(cornerRadius: 13))
            }
            if item.achieved == 1, let timestamp = item.unlockTime, timestamp > 0 {
                HStack(spacing: 8) {
                    Image(systemName: "calendar.badge.checkmark").foregroundStyle(FolioPalette.gold)
                    Text("Unlocked " + Date(timeIntervalSince1970: TimeInterval(timestamp)).formatted(date: .abbreviated, time: .shortened))
                        .font(.system(size: 10, design: .serif)).foregroundStyle(FolioPalette.cream)
                }
            }
            Text("ACHIEVEMENT INTELLIGENCE").font(.system(size: 8, weight: .black, design: .rounded)).tracking(1.4).foregroundStyle(FolioPalette.gold)
            HStack(spacing: 9) {
                achievementMetric(icon: item.achieved == 1 ? "checkmark.seal.fill" : "lock.fill",
                                  value: item.achieved == 1 ? "OWNED" : "LOCKED", label: "YOUR STATUS")
                achievementMetric(icon: "chart.bar.fill", value: percent.map { String(format: "%.1f%%", $0) } ?? "—", label: "GLOBAL UNLOCK RATE")
                achievementMetric(icon: "flame.fill", value: difficulty, label: "EST. DIFFICULTY")
            }
            HStack(spacing: 10) {
                Image(systemName: "person.3.fill").foregroundStyle(FolioPalette.gold)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Global rarity · \(rarity)").font(.system(size: 12, weight: .semibold, design: .serif)).foregroundStyle(FolioPalette.cream)
                    Text(percent.map { String(format: "%.1f%% of tracked players have this achievement", $0) } ?? "Steam has no global percentage available for this achievement.")
                        .font(.system(size: 10, design: .serif)).foregroundStyle(FolioPalette.muted)
                }
                Spacer(minLength: 0)
            }
            Text("Steam publishes global unlock percentages, not exact owner counts. Difficulty and rarity are Folio estimates based on that percentage.")
                .font(.system(size: 9, design: .serif)).lineSpacing(3).foregroundStyle(FolioPalette.muted)
        }
        .padding(16).background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous)).folioGlassSurface(cornerRadius: 18)
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(FolioPalette.gold.opacity(0.20), lineWidth: 1))
    }

    private func achievementMetric(icon: String, value: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Image(systemName: icon).font(.system(size: 12, weight: .bold)).foregroundStyle(FolioPalette.gold)
            Text(value).font(.system(size: 13, weight: .bold, design: .rounded)).foregroundStyle(FolioPalette.cream).lineLimit(1).minimumScaleFactor(0.7)
            Text(label).font(.system(size: 7, weight: .black, design: .rounded)).tracking(0.7).foregroundStyle(FolioPalette.muted).lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading).padding(11)
        .background(FolioPalette.cardElevated, in: RoundedRectangle(cornerRadius: 12))
    }

    private func tutorialPanel(_ item: SteamAchievement) -> some View {
        let query = "\(game.name) \(item.name ?? item.apiname) achievement guide walkthrough"
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "play.rectangle.fill").foregroundStyle(FolioPalette.gold)
                Text("HOW TO EARN THIS TROPHY").font(.system(size: 8, weight: .black, design: .rounded)).tracking(1.3).foregroundStyle(FolioPalette.gold)
                Spacer()
                Text("VIDEO GUIDE").font(.system(size: 7, weight: .black, design: .rounded)).foregroundStyle(FolioPalette.muted)
            }
            Button {
                withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) { showTutorial.toggle() }
            } label: {
                ZStack {
                    RoundedRectangle(cornerRadius: 14).fill(LinearGradient(colors: [FolioPalette.walnut, FolioPalette.cardElevated], startPoint: .topLeading, endPoint: .bottomTrailing))
                    HStack(spacing: 13) {
                        ZStack {
                            Circle().fill(FolioPalette.gold.opacity(0.16)).frame(width: 48, height: 48)
                            Image(systemName: showTutorial ? "chevron.down" : "play.fill").font(.system(size: 16, weight: .bold)).foregroundStyle(FolioPalette.gold)
                        }
                        VStack(alignment: .leading, spacing: 4) {
                            Text(showTutorial ? "Close walkthrough browser" : "Find a video walkthrough").font(.system(size: 13, weight: .semibold, design: .serif)).foregroundStyle(FolioPalette.cream)
                            Text("Search relevant guides for this exact achievement").font(.system(size: 9, design: .serif)).foregroundStyle(FolioPalette.muted)
                        }
                        Spacer(minLength: 0)
                    }.padding(13)
                }.frame(height: 76)
            }.buttonStyle(.plain)
            if showTutorial {
                SteamTutorialBrowser(searchQuery: query)
                    .frame(height: 390)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(FolioPalette.gold.opacity(0.24), lineWidth: 1))
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .padding(16).background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous)).folioGlassSurface(cornerRadius: 18)
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(FolioPalette.gold.opacity(0.20), lineWidth: 1))
    }

    @MainActor
    private func loadAchievements() async {
        isLoading = true
        error = nil
        do {
            async let playerData = steam.fetchAchievements(appID: game.appid)
            async let globalData = steam.fetchGlobalAchievementPercentages(appID: game.appid)
            achievements = try await playerData
            globalPercentages = (try? await globalData) ?? [:]
        } catch {
            self.error = error.localizedDescription
        }
        isLoading = false
        withAnimation(.spring(response: 0.62, dampingFraction: 0.58)) { appeared = true }
    }
}

private struct SteamTutorialBrowser: UIViewRepresentable {
    let searchQuery: String
    func makeUIView(context: Context) -> WKWebView {
        let view = WKWebView()
        view.isOpaque = false
        view.backgroundColor = UIColor(red: 0.055, green: 0.045, blue: 0.035, alpha: 1)
        view.scrollView.contentInsetAdjustmentBehavior = .never
        load(in: view)
        return view
    }
    func updateUIView(_ uiView: WKWebView, context: Context) {
        load(in: uiView)
    }
    private func load(in view: WKWebView) {
        guard var components = URLComponents(string: "https://www.youtube.com/results") else { return }
        components.queryItems = [URLQueryItem(name: "search_query", value: searchQuery)]
        guard let url = components.url else { return }
        if view.url?.absoluteString != url.absoluteString { view.load(URLRequest(url: url)) }
    }
}

// MARK: - Collectible book stamps

struct FolioStampsExperience: View {
    @EnvironmentObject private var library: LibraryStore
    @State private var showSparkles = false

    private var finishedBooks: [Book] {
        library.books.filter { $0.status == .finished }.sorted { $0.addedAt > $1.addedAt }
    }

    var body: some View {
        ZStack {
            FolioAtmosphere(strength: 0.20)
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 22) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text("THE LITTLE THINGS YOU'VE CONQUERED")
                            .font(.system(size: 8, weight: .bold, design: .rounded)).tracking(1.6).foregroundStyle(FolioPalette.gold)
                        Text("Stamp collection")
                            .font(.system(size: 34, design: .serif)).foregroundStyle(FolioPalette.cream)
                    }
                    HStack(spacing: 14) {
                        ZStack {
                            Circle().fill(FolioPalette.gold.opacity(0.12)).frame(width: 68, height: 68)
                            Image(systemName: "rosette").font(.system(size: 34)).foregroundStyle(FolioPalette.gold)
                                .rotationEffect(.degrees(showSparkles ? 14 : -14))
                                .animation(.spring(response: 0.6, dampingFraction: 0.42).repeatForever(autoreverses: true), value: showSparkles)
                        }
                        VStack(alignment: .leading, spacing: 3) {
                            Text("\(finishedBooks.count) stamps earned").font(.system(size: 20, weight: .bold, design: .rounded)).foregroundStyle(FolioPalette.cream)
                            Text("Every finished book leaves a little mark in your story.")
                                .font(.system(size: 11, design: .serif)).foregroundStyle(FolioPalette.muted)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(15).background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous)).folioGlassSurface(cornerRadius: 18)
                    .overlay(RoundedRectangle(cornerRadius: 18).stroke(FolioPalette.gold.opacity(0.22), lineWidth: 1))

                    HStack {
                        Text("YOUR TROPHY SHELF").font(.system(size: 10, weight: .bold, design: .rounded)).tracking(1.5).foregroundStyle(FolioPalette.gold)
                        Spacer()
                        Text("\(finishedBooks.count) / \(library.books.count)").font(.system(size: 9, weight: .bold, design: .rounded)).foregroundStyle(FolioPalette.muted)
                    }

                    if finishedBooks.isEmpty {
                        VStack(spacing: 12) {
                            Image(systemName: "sparkles").font(.system(size: 34)).foregroundStyle(FolioPalette.gold)
                            Text("Your first stamp is waiting").font(.system(size: 21, design: .serif)).foregroundStyle(FolioPalette.cream)
                            Text("Finish a book in your library and it'll appear here as a collectible. The more you read, the bigger your collection gets.")
                                .font(.system(size: 12, design: .serif)).foregroundStyle(FolioPalette.muted).multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity).padding(28)
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous)).folioGlassSurface(cornerRadius: 22)
                    } else {
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                            ForEach(Array(finishedBooks.enumerated()), id: \.element.id) { index, book in
                                BookCompletionStamp(book: book, index: index)
                                    .transition(.asymmetric(insertion: .scale(scale: 0.5).combined(with: .opacity), removal: .opacity))
                            }
                        }
                    }
                    if !library.books.isEmpty {
                        Text("KEEP GOING").font(.system(size: 10, weight: .bold, design: .rounded)).tracking(1.5).foregroundStyle(FolioPalette.gold)
                        HStack(spacing: 8) {
                            Image(systemName: "book.closed.fill").foregroundStyle(FolioPalette.gold)
                            Text("\(library.books.filter { $0.status != .finished }.count) more books to turn into stamps")
                                .font(.system(size: 12, design: .serif)).foregroundStyle(FolioPalette.muted)
                        }
                    }
                }
                .padding(.horizontal, 18).padding(.top, 14).padding(.bottom, 32)
                .frame(maxWidth: 560).frame(maxWidth: .infinity)
            }
        }
        .onAppear { showSparkles = true }
        .animation(.spring(response: 0.52, dampingFraction: 0.72), value: finishedBooks.count)
    }
}

private struct BookCompletionStamp: View {
    let book: Book
    let index: Int
    @State private var popped = false

    var body: some View {
        VStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 19)
                    .fill(LinearGradient(colors: [Color(red: 0.24, green: 0.16, blue: 0.10), FolioPalette.cardElevated], startPoint: .topLeading, endPoint: .bottomTrailing))
                RoundedRectangle(cornerRadius: 19).strokeBorder(FolioPalette.gold.opacity(0.52), style: StrokeStyle(lineWidth: 1.4, dash: [4, 3]))
                VStack(spacing: 8) {
                    Image(systemName: "rosette").font(.system(size: 15, weight: .bold)).foregroundStyle(FolioPalette.gold)
                    FolioCoverCard(book: book, width: 82, height: 112)
                        .rotation3DEffect(.degrees(popped ? 0 : -14), axis: (x: 1, y: 1, z: 0))
                        .shadow(color: .black.opacity(0.35), radius: 9, x: 0, y: 6)
                    HStack(spacing: 4) {
                        Image(systemName: "checkmark.seal.fill")
                        Text("FINISHED")
                    }.font(.system(size: 8, weight: .black, design: .rounded)).tracking(1).foregroundStyle(FolioPalette.gold)
                }.padding(12)
            }
            .frame(height: 180)
            .rotationEffect(.degrees(index.isMultiple(of: 2) ? -1.6 : 1.6))
            Text(book.title).font(.system(size: 12, weight: .bold, design: .rounded)).foregroundStyle(FolioPalette.cream).lineLimit(2).multilineTextAlignment(.center)
            Text(book.author).font(.system(size: 10, design: .serif)).foregroundStyle(FolioPalette.muted).lineLimit(1)
        }
        .scaleEffect(popped ? 1 : 0.88)
        .opacity(popped ? 1 : 0)
        .onAppear {
            withAnimation(.spring(response: 0.55, dampingFraction: 0.58).delay(Double(index) * 0.07)) { popped = true }
        }
    }
}
