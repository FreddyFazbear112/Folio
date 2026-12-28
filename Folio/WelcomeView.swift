import SwiftUI

struct WelcomeView: View {
    @EnvironmentObject private var auth: AuthManager
    var onContinue: () -> Void
    @State private var page = 0
    @State private var breathe = false
    private let cream = Color(red: 0.96, green: 0.93, blue: 0.87)
    private let gold = Color(red: 0.88, green: 0.70, blue: 0.45)
    private let chapters: [(String, String, String, String, String)] = [
        ("YOUR PERSONAL LIBRARY", "Every story has a place.", "Build a collection that feels like your own private bookshelf.", "books.vertical.fill", "Organise To Read, Currently Reading and Read. Open a book to explore its edition and details."),
        ("COLLECT WITH PURPOSE", "Make every edition yours.", "Find books in seconds. Keep the ones you own.", "barcode.viewfinder", "Scan an ISBN, search the catalogue or add a title yourself. Save cover art, edition details and ownership information."),
        ("STEP INTO THE STORY", "A better place to read.", "Your digital books, with a little more magic.", "book.pages", "Import a PDF or EPUB, open it in Folio's immersive reader and return to your saved page whenever you like.")
    ]

    var body: some View {
        ZStack {
            GeometryReader { proxy in
                Image("LibraryRoom").resizable().scaledToFill()
                    .frame(width: proxy.size.width, height: proxy.size.height).clipped()
            }.ignoresSafeArea()
            LinearGradient(colors: [.black.opacity(0.30), Color(red: 0.035, green: 0.027, blue: 0.022).opacity(0.76), .black.opacity(0.94)], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            RadialGradient(colors: [gold.opacity(0.22), .clear], center: .center, startRadius: 5, endRadius: 390).ignoresSafeArea()
            VStack(spacing: 0) {
                HStack {
                    Text(page == 0 ? "A NEW CHAPTER BEGINS" : "YOUR FOLIO GUIDE")
                        .font(.system(size: 9, weight: .bold)).tracking(2.1).foregroundStyle(cream.opacity(0.58))
                    Spacer()
                    if page > 0 {
                        Button("Skip") { onContinue() }.font(.system(size: 12, design: .serif)).foregroundStyle(cream.opacity(0.75))
                    }
                }.padding(.top, 14)
                Spacer(minLength: 12)
                if page == 0 {
                    VStack(spacing: 0) {
                        Image("FolioEmblem").resizable().scaledToFit().frame(width: 184, height: 184)
                            .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 30, style: .continuous).stroke(gold.opacity(0.42), lineWidth: 1))
                            .shadow(color: .black.opacity(0.55), radius: 30, x: 0, y: 18).scaleEffect(breathe ? 1.025 : 0.97)
                        Text("Folio").font(.system(size: 59, design: .serif)).tracking(-1.8).foregroundStyle(cream).padding(.top, 17)
                        Text("Read. Explore. Belong.").font(.system(size: 16, design: .serif)).italic().foregroundStyle(gold).padding(.top, 7)
                        Text("YOUR PERSONAL READING SPACE").font(.system(size: 8, weight: .semibold)).tracking(2.2).foregroundStyle(cream.opacity(0.48)).padding(.top, 24)
                    }.transition(.opacity.combined(with: .scale(scale: 0.96)))
                } else {
                    let chapter = chapters[page - 1]
                    VStack(spacing: 0) {
                        ZStack {
                            Circle().fill(.black.opacity(0.30)).frame(width: 164, height: 164)
                            Circle().stroke(gold.opacity(0.48), lineWidth: 1).frame(width: 164, height: 164)
                            Circle().stroke(gold.opacity(0.14), lineWidth: 17).frame(width: 190, height: 190)
                            Image(systemName: chapter.3).font(.system(size: 55, weight: .ultraLight)).foregroundStyle(gold).symbolRenderingMode(.hierarchical)
                        }.padding(.bottom, 34)
                        Text(chapter.0).font(.system(size: 9, weight: .bold)).tracking(2.2).foregroundStyle(gold).padding(.bottom, 12)
                        Text(chapter.1).font(.system(size: 35, design: .serif)).tracking(-0.9).foregroundStyle(cream).multilineTextAlignment(.center)
                        Text(chapter.2).font(.system(size: 16, design: .serif)).italic().foregroundStyle(cream.opacity(0.80)).multilineTextAlignment(.center).lineSpacing(4).padding(.top, 12)
                        Text(chapter.4).font(.system(size: 13, design: .serif)).foregroundStyle(cream.opacity(0.64)).multilineTextAlignment(.center).lineSpacing(5).padding(.top, 17)
                        HStack(spacing: 9) {
                            Image(systemName: "hand.tap.fill")
                            Text(page == 1 ? "Explore your shelves" : (page == 2 ? "Scan or add a book" : "Open your reader"))
                            Image(systemName: "arrow.up.right")
                        }.font(.system(size: 11, weight: .semibold)).foregroundStyle(gold).padding(.horizontal, 15).padding(.vertical, 11)
                            .background(.ultraThinMaterial, in: Capsule()).overlay(Capsule().strokeBorder(gold.opacity(0.25), lineWidth: 0.8)).padding(.top, 23)
                    }.padding(.horizontal, 5).id(page).transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .move(edge: .leading).combined(with: .opacity)))
                }
                Spacer(minLength: 20)
                if page > 0 {
                    HStack(spacing: 6) {
                        ForEach(1...3, id: \.self) { step in
                            Capsule().fill(page == step ? gold : cream.opacity(0.22)).frame(width: page == step ? 29 : 7, height: 5)
                        }
                    }.padding(.bottom, 20)
                }
                VStack(spacing: 13) {
                    Button {
                        SoundEffects.softTap()
                        if page < 3 { withAnimation(.spring(response: 0.52, dampingFraction: 0.84)) { page += 1 } }
                        else { onContinue() }
                    } label: {
                        HStack { Text(page == 0 ? "Enter the library" : (page == 3 ? "Start reading" : "Continue")); Spacer(); Image(systemName: page == 3 ? "sparkles" : "arrow.right") }
                            .font(.system(size: 15, weight: .semibold, design: .serif)).foregroundStyle(Color(red: 0.12, green: 0.075, blue: 0.04))
                            .padding(.horizontal, 22).frame(maxWidth: .infinity).frame(height: 56)
                            .background(LinearGradient(colors: [Color(red: 0.97, green: 0.82, blue: 0.60), Color(red: 0.72, green: 0.49, blue: 0.27)], startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 17, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 17, style: .continuous).strokeBorder(.white.opacity(0.32), lineWidth: 1))
                            .shadow(color: gold.opacity(0.23), radius: 18, x: 0, y: 8)
                    }.buttonStyle(FolioWelcomePressStyle())
                    if page == 0 {
                        Button { auth.signInWithGoogle() } label: {
                            Label("Already have an account? Sign in", systemImage: "person.crop.circle").font(.system(size: 12, design: .serif)).foregroundStyle(cream.opacity(0.82)).padding(.vertical, 5)
                        }.buttonStyle(.plain)
                    } else {
                        Text("SWIPE TO EXPLORE · STEP \(page) OF 3").font(.system(size: 8, weight: .semibold)).tracking(1.6).foregroundStyle(cream.opacity(0.38))
                    }
                }.padding(.bottom, 25)
            }.padding(.horizontal, 29)
        }
        .contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance: 35).onEnded { value in
            if value.translation.width < -45 && page < 3 {
                withAnimation(.spring(response: 0.52, dampingFraction: 0.84)) { page += 1 }
            } else if value.translation.width > 45 && page > 0 {
                withAnimation(.spring(response: 0.52, dampingFraction: 0.84)) { page -= 1 }
            }
        })
        .onAppear { withAnimation(.easeInOut(duration: 3.2).repeatForever(autoreverses: true)) { breathe = true } }
    }
}

private struct FolioWelcomePressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.scaleEffect(configuration.isPressed ? 0.965 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.58), value: configuration.isPressed)
    }
}
