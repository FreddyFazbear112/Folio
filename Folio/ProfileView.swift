import SwiftUI
import PhotosUI
import UIKit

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
                         .padding(19).background(FolioPalette.card, in: RoundedRectangle(cornerRadius: 18)).overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(FolioPalette.border, lineWidth: 1))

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
                        .padding(19).background(FolioPalette.card, in: RoundedRectangle(cornerRadius: 18))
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
                         .padding(19).background(FolioPalette.card, in: RoundedRectangle(cornerRadius: 18)).overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(FolioPalette.border, lineWidth: 1))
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
        .background(FolioPalette.card, in: RoundedRectangle(cornerRadius: 18))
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
                        .background(FolioPalette.card, in: RoundedRectangle(cornerRadius: 18))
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
                                        selectedGame = game
                                    } label: {
                                        SteamGameCard(game: game)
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
        .sheet(item: $selectedGame) { game in
            SteamGameDetailSheet(game: game, steam: steam)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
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
        }.frame(maxWidth: .infinity).padding(24).background(FolioPalette.card, in: RoundedRectangle(cornerRadius: 18))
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
    @State private var achievements: [SteamAchievement] = []
    @State private var isLoading = true
    @State private var error: String?

    private var unlocked: Int { achievements.filter { $0.achieved == 1 }.count }

    var body: some View {
        ZStack {
            FolioPalette.bg.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    AsyncImage(url: game.headerURL) { image in image.resizable().scaledToFill() } placeholder: {
                        FolioPalette.cardElevated
                    }
                    .frame(height: 145).clipped().clipShape(RoundedRectangle(cornerRadius: 16))
                    Text(game.name).font(.system(size: 25, design: .serif)).foregroundStyle(FolioPalette.cream)
                    HStack {
                        Label("\(game.hoursPlayed) hours", systemImage: "clock.fill")
                        Spacer()
                        Label("\(unlocked)/\(achievements.count) unlocked", systemImage: "trophy.fill")
                    }.font(.system(size: 11, weight: .bold, design: .rounded)).foregroundStyle(FolioPalette.gold)
                    if !achievements.isEmpty {
                        ProgressView(value: Double(unlocked), total: Double(achievements.count))
                            .tint(FolioPalette.gold)
                    }
                    if isLoading { ProgressView().tint(FolioPalette.gold).frame(maxWidth: .infinity).padding() }
                    else if let error { Text(error).font(.caption).foregroundStyle(FolioPalette.muted) }
                    else if achievements.isEmpty {
                        Text("No achievement data available for this game.").font(.system(size: 12, design: .serif)).foregroundStyle(FolioPalette.muted)
                    } else {
                        ForEach(achievements) { item in
                            HStack(spacing: 10) {
                                Image(systemName: item.achieved == 1 ? "trophy.fill" : "lock.fill")
                                    .foregroundStyle(item.achieved == 1 ? FolioPalette.gold : FolioPalette.muted)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(item.name ?? item.apiname).font(.system(size: 12, weight: .semibold)).foregroundStyle(FolioPalette.cream)
                                    if let desc = item.description, !desc.isEmpty {
                                        Text(desc).font(.system(size: 10)).foregroundStyle(FolioPalette.muted)
                                    }
                                }
                                Spacer()
                                if item.achieved == 1 { Image(systemName: "checkmark.seal.fill").foregroundStyle(FolioPalette.gold) }
                            }.padding(10).background(FolioPalette.card, in: RoundedRectangle(cornerRadius: 12))
                        }
                    }
                }.padding(20)
            }
        }
        .task {
            do { achievements = try await steam.fetchAchievements(appID: game.appid) }
            catch { self.error = error.localizedDescription }
            isLoading = false
        }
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
                    .padding(15).background(FolioPalette.card, in: RoundedRectangle(cornerRadius: 18))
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
                        .background(FolioPalette.card, in: RoundedRectangle(cornerRadius: 22))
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
