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
