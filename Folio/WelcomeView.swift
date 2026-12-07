import SwiftUI

struct WelcomeView: View {
    @EnvironmentObject private var auth: AuthManager
    var onContinue: () -> Void
    @State private var page = 0
    @State private var reveal = false

    private let parchment = Color(red: 0.96, green: 0.93, blue: 0.87)
    private let brass = Color(red: 0.88, green: 0.70, blue: 0.45)

    private let chapters: [(eyebrow: String, title: String, subtitle: String, symbol: String, detail: String)] = [
        ("YOUR PERSONAL LIBRARY", "A place for every story.", "Build a collection that feels like your own private bookshelf.", "books.vertical.fill", "Keep your To Read, Reading and Read shelves together. Search your collection or discover books from the wider catalogue."),
        ("MAKE EACH BOOK YOURS", "A little room for detail.", "Find editions, scan an ISBN and shape the way your books look on the shelf.", "barcode.viewfinder", "Use the camera to identify a book, explore cover and edition details, and keep track of the copies you own."),
        ("STEP INSIDE THE STORY", "Reading, made tangible.", "Open a digital edition inside Folio's physical 3D book experience.", "book.pages", "Import a PDF or EPUB, return to your saved page, and use your reading timer to make time for the stories you love.")
    ]

    var body: some View {
        ZStack {
            GeometryReader { proxy in
                Image("LibraryRoom")
                    .resizable().scaledToFill()
                    .frame(width: proxy.size.width, height: proxy.size.height)
                    .clipped()
            }
            .ignoresSafeArea()
            LinearGradient(
                colors: [Color.black.opacity(0.26), Color(red: 0.035, green: 0.027, blue: 0.022).opacity(0.62), Color.black.opacity(0.91)],
                startPoint: .top, endPoint: .bottom
            ).ignoresSafeArea()
            RadialGradient(colors: [brass.opacity(0.18), .clear], center: .center, startRadius: 5, endRadius: 390).ignoresSafeArea()

            VStack(spacing: 0) {
                HStack {
                    if page > 0 {
                        Button("Skip") { onContinue() }
                            .font(.system(size: 12, weight: .medium, design: .serif))
                            .foregroundStyle(parchment.opacity(0.72))
                    } else {
                        Text("A NEW CHAPTER BEGINS")
                            .font(.system(size: 8, weight: .semibold)).tracking(2)
                            .foregroundStyle(parchment.opacity(0.55))
                    }
                    Spacer()
                    if page > 0 {
                        Text("\(page) OF 3")
                            .font(.system(size: 8, weight: .semibold, design: .monospaced))
                            .tracking(1.4).foregroundStyle(brass)
                    }
                }
                .padding(.top, 14)

                Spacer(minLength: 18)
                if page == 0 {
                    Image("FolioEmblem")
                        .resizable().scaledToFit().frame(width: 194, height: 194)
                        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).stroke(brass.opacity(0.38), lineWidth: 1))
                        .shadow(color: .black.opacity(0.5), radius: 28, x: 0, y: 18)
                        .scaleEffect(reveal ? 1 : 0.97)
                    Text("Folio")
                        .font(.system(size: 57, weight: .regular, design: .serif))
                        .tracking(-1.6).foregroundStyle(parchment).padding(.top, 18)
                    Text("Read. Explore. Belong.")
                        .font(.system(size: 16, weight: .regular, design: .serif))
                        .italic().foregroundStyle(brass).padding(.top, 8)
                } else {
                    let chapter = chapters[page - 1]
                    VStack(spacing: 0) {
                        ZStack {
                            Circle().fill(.black.opacity(0.28)).frame(width: 174, height: 174)
                            Circle().stroke(brass.opacity(0.42), lineWidth: 0.8).frame(width: 174, height: 174)
                            Circle().stroke(brass.opacity(0.15), lineWidth: 18).frame(width: 202, height: 202)
                            Image(systemName: chapter.symbol)
                                .font(.system(size: 57, weight: .ultraLight))
                                .foregroundStyle(brass)
                                .symbolRenderingMode(.hierarchical)
                        }
                        .padding(.bottom, 40)
                        Text(chapter.eyebrow)
                            .font(.system(size: 8, weight: .semibold)).tracking(2.2)
                            .foregroundStyle(brass).padding(.bottom, 13)
                        Text(chapter.title)
                            .font(.system(size: 36, weight: .regular, design: .serif))
                            .tracking(-0.9).foregroundStyle(parchment)
                            .multilineTextAlignment(.center)
                        Text(chapter.subtitle)
                            .font(.system(size: 15, weight: .regular, design: .serif))
                            .italic().foregroundStyle(parchment.opacity(0.78))
                            .multilineTextAlignment(.center).lineSpacing(4)
                            .padding(.top, 14)
                        Text(chapter.detail)
                            .font(.system(size: 12, weight: .regular, design: .serif))
                            .foregroundStyle(parchment.opacity(0.56))
                            .multilineTextAlignment(.center).lineSpacing(4)
                            .padding(.top, 18)
                    }
                    .padding(.horizontal, 8)
                    .transition(.opacity.combined(with: .move(edge: .trailing)))
                }

                Spacer(minLength: 22)
                if page > 0 {
                    HStack(spacing: 7) {
                        ForEach(1...3, id: \.self) { dot in
                            Capsule().fill(page == dot ? brass : parchment.opacity(0.25))
                                .frame(width: page == dot ? 24 : 6, height: 5)
                        }
                    }.padding(.bottom, 21)
                }
                VStack(spacing: 14) {
                    Button {
                        if page < 3 {
                            withAnimation(.spring(response: 0.48, dampingFraction: 0.88)) { page += 1 }
                            SoundEffects.softTap()
                        } else {
                            onContinue()
                        }
                    } label: {
                        HStack {
                            Text(page == 0 ? "Begin your journey" : (page == 3 ? "Enter Folio" : "Continue"))
                            Spacer()
                            Image(systemName: "arrow.right")
                        }
                        .font(.system(size: 14, weight: .semibold, design: .serif))
                        .foregroundStyle(Color(red: 0.12, green: 0.075, blue: 0.04))
                        .padding(.horizontal, 21).frame(maxWidth: .infinity).frame(height: 54)
                        .background(LinearGradient(colors: [Color(red: 0.94, green: 0.77, blue: 0.52), Color(red: 0.72, green: 0.49, blue: 0.27)], startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 14))
                        .shadow(color: brass.opacity(0.18), radius: 15, x: 0, y: 7)
                    }
                    .buttonStyle(.plain)
                    if page == 0 {
                        Button { auth.signInWithGoogle() } label: {
                            Text("Already have an account? Sign in")
                                .font(.system(size: 12, weight: .medium, design: .serif))
                                .foregroundStyle(parchment.opacity(0.8)).padding(.vertical, 5)
                        }
                        .buttonStyle(.plain)
                    }
                }
                Text("YOUR PERSONAL READING SPACE")
                    .font(.system(size: 8, weight: .medium)).tracking(2)
                    .foregroundStyle(parchment.opacity(0.43))
                    .padding(.top, 20).padding(.bottom, 25)
            }
            .padding(.horizontal, 31)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 4).repeatForever(autoreverses: true)) { reveal = true }
        }
    }
}
