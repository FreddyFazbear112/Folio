import SwiftUI

struct WelcomeView: View {
    @EnvironmentObject private var auth: AuthManager
    @EnvironmentObject private var library: LibraryStore
    let onContinue: () -> Void

    @State private var page = 0
    @State private var flipped = false
    @State private var selectedFeature = "games"
    @State private var breathe = false
    @State private var glow = false

    private let cream = Color(red: 0.96, green: 0.93, blue: 0.87)
    private let gold = Color(red: 0.88, green: 0.70, blue: 0.45)
    private let ink = Color(red: 0.045, green: 0.032, blue: 0.025)
    private let pageCount = 4

    var body: some View {
        ZStack {
            GeometryReader { proxy in
                Image("LibraryRoom")
                    .resizable()
                    .scaledToFill()
                    .frame(width: proxy.size.width, height: proxy.size.height)
                    .clipped()
            }
            .ignoresSafeArea()

            LinearGradient(
                colors: [ink.opacity(0.34), ink.opacity(0.82), ink.opacity(0.97)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            RadialGradient(
                colors: [gold.opacity(glow ? 0.25 : 0.13), .clear],
                center: .init(x: 0.5, y: 0.46),
                startRadius: 8,
                endRadius: 390
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                header
                Spacer(minLength: 18)

                Group {
                    switch page {
                    case 0: welcomeChapter
                    case 1: shelfChapter
                    case 2: collectChapter
                    default: readingChapter
                    }
                }
                .id(page)
                .transition(.asymmetric(
                    insertion: .move(edge: .trailing).combined(with: .opacity),
                    removal: .move(edge: .leading).combined(with: .opacity)
                ))

                Spacer(minLength: 20)
                footer
            }
            .padding(.horizontal, 27)
            .padding(.top, 12)
            .padding(.bottom, 22)
        }
        .preferredColorScheme(.dark)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 42)
                .onEnded { value in
                    if value.translation.width < -48 { advance() }
                    else if value.translation.width > 48 { retreat() }
                }
        )
        .onAppear {
            withAnimation(.easeInOut(duration: 3.2).repeatForever(autoreverses: true)) {
                breathe = true
            }
            withAnimation(.easeInOut(duration: 4.8).repeatForever(autoreverses: true)) {
                glow = true
            }
        }
    }

    private var header: some View {
        HStack {
            HStack(spacing: 8) {
                Image(systemName: "book.closed.fill")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(gold)
                Text(page == 0 ? "A NEW CHAPTER BEGINS" : "YOUR INTERACTIVE GUIDE")
                    .font(.system(size: 9, weight: .bold, design: .rounded))
                    .tracking(1.7)
                    .foregroundStyle(cream.opacity(0.66))
            }
            Spacer()
            Button("Skip") { onContinue() }
                .font(.system(size: 12, weight: .medium, design: .serif))
                .foregroundStyle(cream.opacity(0.72))
                .opacity(page == 0 ? 0 : 1)
                .disabled(page == 0)
        }
    }

    private var welcomeChapter: some View {
        VStack(spacing: 0) {
            Image("FolioEmblem")
                .resizable()
                .scaledToFit()
                .frame(width: 178, height: 178)
                .clipShape(RoundedRectangle(cornerRadius: 31, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 31, style: .continuous)
                        .strokeBorder(gold.opacity(0.48), lineWidth: 1)
                }
                .shadow(color: gold.opacity(0.18), radius: 32, x: 0, y: 15)
                .scaleEffect(breathe ? 1.025 : 0.975)

            Text("Folio")
                .font(.system(size: 61, weight: .regular, design: .serif))
                .tracking(-2.2)
                .foregroundStyle(cream)
                .padding(.top, 17)

            Text("Read. Explore. Belong.")
                .font(.system(size: 16, design: .serif))
                .italic()
                .foregroundStyle(gold)
                .padding(.top, 5)

            Text("A READING SPACE THAT FEELS LIKE YOURS")
                .font(.system(size: 8, weight: .semibold, design: .rounded))
                .tracking(2.0)
                .foregroundStyle(cream.opacity(0.47))
                .padding(.top, 25)
        }
    }

    private var shelfChapter: some View {
        VStack(spacing: 18) {
            chapterEyebrow("01 · BUILD YOUR COLLECTION")
            Text("Every story\ngets its own place.")
                .font(.system(size: 36, weight: .regular, design: .serif))
                .tracking(-1.1)
                .multilineTextAlignment(.center)
                .foregroundStyle(cream)

            Text("Tap the book to turn it over. Choose a shelf and watch its details change.")
                .font(.system(size: 13, design: .serif))
                .lineSpacing(4)
                .multilineTextAlignment(.center)
                .foregroundStyle(cream.opacity(0.69))
                .padding(.horizontal, 8)

            Button {
                withAnimation(.spring(response: 0.58, dampingFraction: 0.72)) { flipped.toggle() }
                SoundEffects.softTap()
            } label: {
                ZStack {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(LinearGradient(
                            colors: [Color(red: 0.32, green: 0.20, blue: 0.13), Color(red: 0.10, green: 0.075, blue: 0.055)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ))
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(gold.opacity(0.55), lineWidth: 1)
                    if flipped {
                        VStack(spacing: 9) {
                            Image(systemName: "bookmark.fill").font(.system(size: 23)).foregroundStyle(gold)
                            Text("YOUR EDITION").font(.system(size: 9, weight: .bold)).tracking(1.5).foregroundStyle(gold)
                            Text("Author · ISBN · Notes").font(.system(size: 12, design: .serif)).foregroundStyle(cream)
                            Text("Tap to turn back").font(.system(size: 9, design: .rounded)).foregroundStyle(cream.opacity(0.5))
                        }
                    } else {
                        VStack(spacing: 9) {
                            Image(systemName: "book.closed.fill").font(.system(size: 35)).foregroundStyle(gold)
                            Text("THE NEXT CHAPTER").font(.system(size: 9, weight: .bold)).tracking(1.6).foregroundStyle(gold)
                            Text("Tap to explore").font(.system(size: 11, design: .serif)).foregroundStyle(cream.opacity(0.7))
                        }
                    }
                }
                .frame(width: 222, height: 154)
                .rotation3DEffect(.degrees(flipped ? 180 : 0), axis: (x: 0, y: 1, z: 0))
                .shadow(color: .black.opacity(0.4), radius: 22, x: 0, y: 13)
            }
            .buttonStyle(FolioWelcomePressStyle())
            .accessibilityLabel(flipped ? "Show book cover" : "Turn book to show edition details")

            HStack(spacing: 7) {
                Image(systemName: "books.vertical.fill")
                Text("TO READ")
                Image(systemName: "arrow.right")
                Text("READING")
                Image(systemName: "arrow.right")
                Text("READ")
            }
            .font(.system(size: 8, weight: .bold, design: .rounded))
            .tracking(0.55)
            .foregroundStyle(gold)
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(.ultraThinMaterial, in: Capsule())
            .overlay(Capsule().strokeBorder(gold.opacity(0.22), lineWidth: 0.8))
        }
    }

    private var collectChapter: some View {
        VStack(spacing: 18) {
            chapterEyebrow("02 · COLLECT & CONNECT")
            Text("Your worlds,\none home.")
                .font(.system(size: 37, weight: .regular, design: .serif))
                .tracking(-1.1)
                .multilineTextAlignment(.center)
                .foregroundStyle(cream)

            Text("Folio brings your reading life together with the things you love beyond the page.")
                .font(.system(size: 13, design: .serif))
                .lineSpacing(4)
                .multilineTextAlignment(.center)
                .foregroundStyle(cream.opacity(0.69))

            VStack(spacing: 10) {
                featureTile(
                    id: "games",
                    icon: "gamecontroller.fill",
                    title: "Steam game library",
                    detail: "Your games, playtime and achievements."
                )
                featureTile(
                    id: "stamps",
                    icon: "rosette",
                    title: "Collectible book stamps",
                    detail: "A trophy for every story you finish."
                )
                featureTile(
                    id: "community",
                    icon: "person.2.fill",
                    title: "Reading community",
                    detail: "Reviews, notes and conversations."
                )
            }

            Text("Tap a feature to preview what awaits.")
                .font(.system(size: 10, design: .serif))
                .foregroundStyle(gold.opacity(0.85))
        }
    }

    private var readingChapter: some View {
        VStack(spacing: 18) {
            chapterEyebrow("03 · MAKE IT YOURS")
            Text("Settle in.\nStart anywhere.")
                .font(.system(size: 38, weight: .regular, design: .serif))
                .tracking(-1.1)
                .multilineTextAlignment(.center)
                .foregroundStyle(cream)

            ZStack {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(LinearGradient(
                        colors: [Color(red: 0.23, green: 0.15, blue: 0.10), Color(red: 0.07, green: 0.055, blue: 0.045)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ))
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .strokeBorder(gold.opacity(0.28), lineWidth: 1)
                VStack(spacing: 14) {
                    Image(systemName: "book.pages")
                        .font(.system(size: 38, weight: .ultraLight))
                        .foregroundStyle(gold)
                        .symbolEffect(.bounce, value: page)
                    Text("YOUR READING SPACE")
                        .font(.system(size: 9, weight: .bold, design: .rounded))
                        .tracking(1.7)
                        .foregroundStyle(gold)
                    Text(library.books.isEmpty ? "Your first story is waiting." : "\(library.books.count) stories are already on your shelves.")
                        .font(.system(size: 17, design: .serif))
                        .foregroundStyle(cream)
                        .multilineTextAlignment(.center)
                    Text("Import a PDF or EPUB, scan a book, or explore the catalogue.")
                        .font(.system(size: 11, design: .serif))
                        .foregroundStyle(cream.opacity(0.63))
                        .multilineTextAlignment(.center)
                }
                .padding(23)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 208)
            .shadow(color: .black.opacity(0.34), radius: 24, x: 0, y: 12)

            Text("Your shelves and reading progress stay on this device. You can connect accounts whenever you're ready.")
                .font(.system(size: 11, design: .serif))
                .lineSpacing(3)
                .multilineTextAlignment(.center)
                .foregroundStyle(cream.opacity(0.62))
        }
    }

    private var footer: some View {
        VStack(spacing: 15) {
            HStack(spacing: 6) {
                ForEach(0..<pageCount, id: \.self) { index in
                    Capsule()
                        .fill(index == page ? gold : cream.opacity(0.22))
                        .frame(width: index == page ? 27 : 6, height: 5)
                        .animation(.spring(response: 0.36, dampingFraction: 0.75), value: page)
                }
            }

            Button {
                SoundEffects.softTap()
                if page < pageCount - 1 { advance() }
                else { onContinue() }
            } label: {
                HStack {
                    Text(page == 0 ? "Enter the guide" : (page == pageCount - 1 ? "Enter Folio" : "Continue"))
                    Spacer()
                    Image(systemName: page == pageCount - 1 ? "sparkles" : "arrow.right")
                }
                .font(.system(size: 15, weight: .semibold, design: .serif))
                .foregroundStyle(ink)
                .padding(.horizontal, 19)
                .frame(maxWidth: .infinity)
                .frame(height: 53)
                .background(LinearGradient(colors: [Color(red: 0.96, green: 0.83, blue: 0.64), gold], startPoint: .topLeading, endPoint: .bottomTrailing), in: Capsule())
                .shadow(color: gold.opacity(0.19), radius: 16, x: 0, y: 7)
            }
            .buttonStyle(FolioWelcomePressStyle())

            if page == 0 {
                Button { auth.signInWithGoogle() } label: {
                    Label("Already have an account? Sign in", systemImage: "person.crop.circle")
                        .font(.system(size: 12, design: .serif))
                        .foregroundStyle(cream.opacity(0.78))
                }
                .buttonStyle(.plain)
            } else {
                HStack {
                    Button("Back") { retreat() }
                        .font(.system(size: 11, weight: .medium, design: .serif))
                        .foregroundStyle(cream.opacity(0.62))
                    Spacer()
                    Text("SWIPE TO EXPLORE · \(page) OF 3")
                        .font(.system(size: 8, weight: .semibold, design: .rounded))
                        .tracking(1.2)
                        .foregroundStyle(cream.opacity(0.38))
                    Spacer()
                    Button("Skip") { onContinue() }
                        .font(.system(size: 11, weight: .medium, design: .serif))
                        .foregroundStyle(cream.opacity(0.62))
                }
            }
        }
    }

    private func chapterEyebrow(_ value: String) -> some View {
        Text(value)
            .font(.system(size: 9, weight: .bold, design: .rounded))
            .tracking(1.8)
            .foregroundStyle(gold)
    }

    private func featureTile(id: String, icon: String, title: String, detail: String) -> some View {
        let active = selectedFeature == id
        return Button {
            withAnimation(.spring(response: 0.38, dampingFraction: 0.72)) { selectedFeature = id }
            SoundEffects.softTap()
        } label: {
            HStack(spacing: 13) {
                Image(systemName: icon)
                    .font(.system(size: 20, weight: .medium))
                    .foregroundStyle(active ? ink : gold)
                    .frame(width: 43, height: 43)
                    .background(active ? gold : gold.opacity(0.11), in: RoundedRectangle(cornerRadius: 13))
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(.system(size: 14, weight: .semibold, design: .serif)).foregroundStyle(cream)
                    Text(detail).font(.system(size: 10, design: .serif)).foregroundStyle(cream.opacity(0.58))
                }
                Spacer()
                Image(systemName: active ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(active ? gold : cream.opacity(0.25))
            }
            .padding(12)
            .background(active ? gold.opacity(0.10) : .black.opacity(0.24), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(active ? gold.opacity(0.45) : .white.opacity(0.09), lineWidth: 0.9))
            .scaleEffect(active ? 1.015 : 1)
        }
        .buttonStyle(FolioWelcomePressStyle())
    }

    private func advance() {
        guard page < pageCount - 1 else { return }
        withAnimation(.spring(response: 0.52, dampingFraction: 0.84)) { page += 1 }
    }

    private func retreat() {
        guard page > 0 else { return }
        withAnimation(.spring(response: 0.52, dampingFraction: 0.84)) { page -= 1 }
    }
}

private struct FolioWelcomePressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.965 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.58), value: configuration.isPressed)
    }
}
