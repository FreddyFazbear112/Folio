import SwiftUI

struct ProfileView: View {
    @AppStorage("folio.readerName") private var name = ""
    @AppStorage("folio.readerBio") private var bio = ""
    @State private var saved = false

    var body: some View {
        NavigationStack {
            ZStack {
                FolioPalette.bg.ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 22) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("FOLIO · YOUR SPACE")
                                .font(.system(size: 9, weight: .semibold)).tracking(2)
                                .foregroundStyle(FolioPalette.gold)
                            Text("Your profile")
                                .font(.system(size: 32, design: .serif))
                                .foregroundStyle(FolioPalette.cream)
                            Text("A little corner that belongs to you.")
                                .font(.system(size: 13, design: .serif))
                                .foregroundStyle(FolioPalette.muted)
                        }
                        HStack(spacing: 14) {
                            ZStack {
                                Circle().fill(FolioPalette.goldSoft).frame(width: 64, height: 64)
                                Image(systemName: "person.crop.circle.fill")
                                    .font(.system(size: 34, weight: .ultraLight))
                                    .foregroundStyle(FolioPalette.gold)
                            }
                            VStack(alignment: .leading, spacing: 4) {
                                Text(name.isEmpty ? "A Folio reader" : name)
                                    .font(.system(size: 19, design: .serif))
                                    .foregroundStyle(FolioPalette.cream)
                                Text("LOCAL PROFILE")
                                    .font(.system(size: 8, weight: .semibold)).tracking(1.7)
                                    .foregroundStyle(FolioPalette.gold)
                            }
                        }
                        .padding(18)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(FolioPalette.card, in: RoundedRectangle(cornerRadius: 16))
                        VStack(alignment: .leading, spacing: 12) {
                            Text("DISPLAY NAME").font(.system(size: 9, weight: .semibold)).tracking(1.5).foregroundStyle(FolioPalette.muted)
                            TextField("Your name", text: $name)
                                .textInputAutocapitalization(.words)
                                .padding(14).background(FolioPalette.cardElevated, in: RoundedRectangle(cornerRadius: 10))
                            Text("ABOUT YOU").font(.system(size: 9, weight: .semibold)).tracking(1.5).foregroundStyle(FolioPalette.muted)
                            TextField("A sentence about your reading life…", text: $bio, axis: .vertical)
                                .lineLimit(3...5)
                                .padding(14).background(FolioPalette.cardElevated, in: RoundedRectangle(cornerRadius: 10))
                            Button {
                                name = name.trimmingCharacters(in: .whitespacesAndNewlines)
                                bio = bio.trimmingCharacters(in: .whitespacesAndNewlines)
                                saved = true
                                SoundEffects.softTap()
                            } label: {
                                Text("Save profile")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(FolioPalette.bg)
                                    .frame(maxWidth: .infinity).padding(.vertical, 14)
                                    .background(FolioPalette.gold, in: Capsule())
                            }
                            .buttonStyle(.plain)
                            if saved {
                                Text("Saved on this iPhone.")
                                    .font(.system(size: 11)).foregroundStyle(FolioPalette.muted)
                            }
                        }
                        .padding(18)
                        .background(FolioPalette.card, in: RoundedRectangle(cornerRadius: 16))
                        VStack(alignment: .leading, spacing: 7) {
                            Text("ACCOUNT FEATURES")
                                .font(.system(size: 9, weight: .semibold)).tracking(1.5)
                                .foregroundStyle(FolioPalette.gold)
                            Text("Sign-in and online community features are taking a break while we finish the core Folio experience. Your books, files and reading progress stay on your device.")
                                .font(.system(size: 12, design: .serif)).lineSpacing(4)
                                .foregroundStyle(FolioPalette.muted)
                        }
                        .padding(18)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(FolioPalette.card, in: RoundedRectangle(cornerRadius: 16))
                    }
                    .padding(22)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }
}
