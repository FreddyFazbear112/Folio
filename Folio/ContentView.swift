import SwiftUI

enum FolioPalette {
    static let bg = Color(red: 0.06, green: 0.05, blue: 0.04)
    static let card = Color(red: 0.11, green: 0.09, blue: 0.08)
    static let cardElevated = Color(red: 0.15, green: 0.12, blue: 0.10)
    static let border = Color.white.opacity(0.09)
    static let gold = Color(red: 0.85, green: 0.71, blue: 0.49)
    static let cream = Color(red: 0.96, green: 0.93, blue: 0.87)
    static let muted = Color(red: 0.68, green: 0.63, blue: 0.56)
    static let walnut = Color(red: 0.20, green: 0.14, blue: 0.10)
    static let goldSoft = Color(red: 0.85, green: 0.71, blue: 0.49).opacity(0.13)
}

enum FolioTab: Hashable { case home, library, discover, games, stats, stamps, more }

struct ContentView: View {
    @EnvironmentObject var library: LibraryStore
    @AppStorage("folio.hasWelcomed") private var hasWelcomed = false

    @State private var tab: FolioTab = .home
    @State private var selectedBook: Book?
    @State private var readerBook: Book?
    @State private var showImport = false
    @State private var launchFinished = false
    @Namespace private var dockMotion

    var body: some View {
        ZStack {
            ZStack {
                Image("LibraryRoom")
                    .resizable()
                    .scaledToFill()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .clipped()
                    .ignoresSafeArea()
                LinearGradient(
                    colors: [
                        Color.black.opacity(0.42),
                        FolioPalette.bg.opacity(0.78),
                        Color.black.opacity(0.72)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
                RadialGradient(colors: [FolioPalette.gold.opacity(0.10), .clear], center: .topTrailing, startRadius: 8, endRadius: 420)
                    .ignoresSafeArea()
            }

            if !launchFinished {
                FolioLaunchScreen().transition(.opacity).zIndex(10)
            } else if !hasWelcomed {
                WelcomeView {
                    withAnimation(.spring(response: 0.48, dampingFraction: 0.86)) {
                        hasWelcomed = true
                    }
                }
                .transition(.opacity.combined(with: .scale(scale: 0.97)))
            } else {
                VStack(spacing: 0) {
                    activeTabView
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .id(tab)
                        .transition(.asymmetric(
                            insertion: .move(edge: .bottom).combined(with: .opacity),
                            removal: .opacity
                        ))
                    liquidGlassDock
                        .padding(.horizontal, 17)
                        .padding(.top, 8)
                        .padding(.bottom, 7)
                }
                .transition(.opacity)
            }
        }
        .animation(.spring(response: 0.48, dampingFraction: 0.84), value: tab)
        .task {
            // Wait for the persisted library to hydrate instead of showing a timer pretending to load data.
            while !library.isReady && !Task.isCancelled { await Task.yield() }
            guard !Task.isCancelled else { return }
            withAnimation(.easeInOut(duration: 0.48)) { launchFinished = true }
        }
        .preferredColorScheme(.dark)
        .sheet(item: $selectedBook) { book in
            BookPreview3D(book: book) { target in
                selectedBook = nil
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                    readerBook = target
                }
            }
        }
        .fullScreenCover(item: $readerBook) { book in
            if let url = library.digitalFileURL(for: book) {
                Folio3DBookReader(
                    url: url,
                    title: book.title,
                    coverURL: book.coverURL,
                    initialPage: max(1, book.currentPage ?? 1)
                ) { cur, tot in
                    library.updateReadingDetails(book, currentPage: cur, totalPages: tot, note: book.readingNote)
                }
            }
        }
    }

    @ViewBuilder
    private var activeTabView: some View {
        switch tab {
        case .home:
            FolioHomeExperience(
                onSelect: { selectedBook = $0 },
                onPlay: { book in
                    if library.digitalFileURL(for: book) != nil { readerBook = book }
                    else { selectedBook = book }
                },
                onSeeLibrary: { selectTab(.library) },
                onProfile: { selectTab(.more) }
            )
        case .library:
            FolioLibraryExperience(onSelect: { selectedBook = $0 }, onImport: { showImport = true })
        case .discover:
            CommunityView()
        case .games:
            FolioGamesExperience()
        case .stats:
            FolioStatsTab()
        case .stamps:
            FolioStampsExperience()
        case .more:
            ProfileView()
        }
    }

    private var liquidGlassDock: some View {
        HStack(spacing: 2) {
            dockButton(.home, title: "Home", symbol: "house.fill")
            dockButton(.library, title: "Library", symbol: "books.vertical.fill")
            dockButton(.discover, title: "Discover", symbol: "sparkle.magnifyingglass")
            dockButton(.games, title: "Games", symbol: "gamecontroller.fill")
            dockButton(.stats, title: "Stats", symbol: "chart.bar.xaxis")
            dockButton(.stamps, title: "Stamps", symbol: "rosette")
            dockButton(.more, title: "More", symbol: "ellipsis")
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 7)
        .background {
            Capsule()
                .fill(.ultraThinMaterial)
                .environment(\.colorScheme, .dark)
                .overlay {
                    Capsule().fill(
                        LinearGradient(
                            colors: [.white.opacity(0.11), .white.opacity(0.025), FolioPalette.gold.opacity(0.055)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                }
        }
        .overlay {
            Capsule().strokeBorder(
                LinearGradient(
                    colors: [.white.opacity(0.30), .white.opacity(0.07), FolioPalette.gold.opacity(0.18)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                lineWidth: 0.9
            )
        }
        .shadow(color: .black.opacity(0.34), radius: 22, x: 0, y: 11)
        .shadow(color: FolioPalette.gold.opacity(0.07), radius: 18, x: 0, y: 0)
        .modifier(FolioNativeGlassCapsule())
    }

    private func dockButton(_ target: FolioTab, title: String, symbol: String) -> some View {
        let active = tab == target
        return Button {
            selectTab(target)
        } label: {
            VStack(spacing: 5) {
                ZStack {
                    if active {
                        Capsule()
                            .fill(FolioPalette.gold.opacity(0.17))
                            .matchedGeometryEffect(id: "folio.dock.selection", in: dockMotion)
                            .overlay {
                                Capsule().strokeBorder(FolioPalette.gold.opacity(0.24), lineWidth: 0.7)
                            }
                    }
                    Image(systemName: symbol)
                        .font(.system(size: 17, weight: active ? .semibold : .regular))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(active ? FolioPalette.gold : FolioPalette.cream.opacity(0.68))
                        .scaleEffect(active ? 1.12 : 1)
                        .offset(y: active ? -1 : 0)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 34)
                Text(title)
                    .font(.system(size: 9, weight: active ? .semibold : .medium, design: .rounded))
                    .tracking(0.1)
                    .foregroundStyle(active ? FolioPalette.gold : FolioPalette.cream.opacity(0.56))
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(FolioDockPressStyle())
        .accessibilityLabel(title)
        .accessibilityAddTraits(active ? .isSelected : [])
    }

    private func selectTab(_ target: FolioTab) {
        guard tab != target else {
            // A second tap on the active destination gives a satisfying tactile response.
            SoundEffects.softTap()
            return
        }
        SoundEffects.softTap()
        withAnimation(.spring(response: 0.42, dampingFraction: 0.76, blendDuration: 0.12)) {
            tab = target
        }
    }
}

private struct FolioDockPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.91 : 1)
            .animation(.spring(response: 0.26, dampingFraction: 0.58), value: configuration.isPressed)
    }
}

struct FolioHomeTab: View {
    @EnvironmentObject var library: LibraryStore
    var onSelect: (Book) -> Void
    var onPlay: (Book) -> Void
    var onSeeLibrary: () -> Void
    var onProfile: () -> Void

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 20) {
                HStack(alignment: .center) {
                    Text("Folio")
                        .font(.system(size: 35, weight: .regular, design: .serif))
                        .tracking(-1.2)
                        .foregroundStyle(FolioPalette.cream)
                    Spacer()
                    Button(action: onProfile) {
                        Image(systemName: "person.crop.circle")
                            .font(.system(size: 25, weight: .light))
                            .foregroundStyle(FolioPalette.gold)
                            .frame(width: 42, height: 42)
                    }.buttonStyle(.plain)
                }
                VStack(alignment: .leading, spacing: 1) {
                    Text(greetingTitle)
                        .font(.system(size: 29, weight: .regular, design: .serif))
                        .tracking(-0.8)
                        .lineSpacing(-1)
                        .foregroundStyle(FolioPalette.cream)
                }.padding(.top, 2)

                if let current = library.continueReadingBook {
                    continueCard(current)
                }

                HStack {
                    Text("Your Library").font(.system(size: 20, design: .serif)).foregroundStyle(FolioPalette.cream)
                    Spacer()
                    Button("See all >", action: onSeeLibrary).font(.caption).foregroundStyle(FolioPalette.gold)
                }

                HStack(spacing: 10) {
                    statBox("book.closed.fill", "All Books", "\(library.books.count)")
                    statBox("star.fill", "Favorites", "\(library.favoriteBooks.count)")
                    statBox("clock.arrow.circlepath", "Recently Read", "\(library.recentlyReadBooks.count)")
                }

                if !library.recentlyAddedBooks.isEmpty {
                    HStack {
                        Text("Recently Added").font(.system(size: 20, design: .serif)).foregroundStyle(FolioPalette.cream)
                        Spacer()
                        Button("See all >", action: onSeeLibrary).font(.caption).foregroundStyle(FolioPalette.gold)
                    }
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(library.recentlyAddedBooks.prefix(8)) { book in
                                Button { onSelect(book) } label: {
                                    VStack(alignment: .leading, spacing: 6) {
                                        FolioCoverCard(book: book, width: 108, height: 158)
                                        Text(book.title).font(.caption.weight(.semibold)).foregroundStyle(FolioPalette.cream).lineLimit(1)
                                        Text(book.author).font(.caption2).foregroundStyle(FolioPalette.muted).lineLimit(1)
                                    }
                                    .frame(width: 108)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 12)
            .padding(.bottom, 24)
        }
    }

    private var greetingTitle: String {
        let hour = Calendar.current.component(.hour, from: .now)
        let greeting = hour < 12 ? "Good morning" : (hour < 18 ? "Good afternoon" : "Good evening")
        let reader = UserDefaults.standard.string(forKey: "folio.readerName")?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return reader.isEmpty ? "\(greeting),\nReader 👋" : "\(greeting),\n\(reader) 👋"
    }

    private func continueCard(_ book: Book) -> some View {
        Button { onSelect(book) } label: {
            HStack(spacing: 14) {
                FolioCoverCard(book: book, width: 62, height: 92)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Continue Reading").font(.caption2.weight(.semibold)).foregroundStyle(FolioPalette.gold)
                    Text(book.title).font(.system(size: 18, weight: .semibold, design: .serif)).foregroundStyle(FolioPalette.cream).lineLimit(1)
                    Text(book.author).font(.caption).foregroundStyle(FolioPalette.muted).lineLimit(1)
                    Text(book.timeLeftLabel).font(.caption2).foregroundStyle(FolioPalette.muted)
                }
                Spacer()
                Button { library.markOpened(book); onPlay(book) } label: {
                    Image(systemName: "play.fill")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.black)
                        .frame(width: 38, height: 38)
                        .background(FolioPalette.gold, in: Circle())
                }
                .buttonStyle(.plain)
            }
            .padding(14)
            .background {
                RoundedRectangle(cornerRadius: 18).fill(
                    LinearGradient(colors: [Color(red: 0.19, green: 0.14, blue: 0.11), FolioPalette.card], startPoint: .topLeading, endPoint: .bottomTrailing)
                )
                RoundedRectangle(cornerRadius: 18).strokeBorder(.white.opacity(0.13), lineWidth: 1)
            }
            .shadow(color: .black.opacity(0.20), radius: 18, x: 0, y: 10)
        }
        .buttonStyle(.plain)
    }

    private func statBox(_ icon: String, _ title: String, _ count: String) -> some View {
        Button(action: onSeeLibrary) {
            VStack(spacing: 10) {
                Image(systemName: icon).font(.system(size: 21, weight: .regular)).foregroundStyle(FolioPalette.gold)
                Text(title).font(.system(size: 11, weight: .medium, design: .serif)).foregroundStyle(FolioPalette.cream).lineLimit(2).multilineTextAlignment(.center)
                Text("(\(count))").font(.system(size: 10)).foregroundStyle(FolioPalette.muted)
            }
            .frame(maxWidth: .infinity).frame(height: 104)
            .padding(.horizontal, 5)
            .background(FolioPalette.card.opacity(0.92), in: RoundedRectangle(cornerRadius: 15))
            .overlay(RoundedRectangle(cornerRadius: 15).strokeBorder(.white.opacity(0.07), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}

struct FolioCoverCard: View {
    let book: Book
    let width: CGFloat
    let height: CGFloat

    var body: some View {
        Group {
            if let str = book.coverURL, let url = URL(string: str) {
                AsyncImage(url: url) { phase in
                    if case .success(let img) = phase { img.resizable().scaledToFill() }
                    else { placeholder }
                }
            } else {
                placeholder
            }
        }
        .frame(width: width, height: height)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(FolioPalette.border, lineWidth: 1))
    }

    private var placeholder: some View {
        ZStack {
            Color(red: 0.20, green: 0.15, blue: 0.11)
            Text(book.title)
                .font(.system(size: max(10, width * 0.13), weight: .semibold, design: .serif))
                .foregroundStyle(FolioPalette.gold)
                .multilineTextAlignment(.center)
                .padding(6)
        }
    }
}


private struct FolioNativeGlassCapsule: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) { content.glassEffect(.regular.interactive(), in: Capsule()) }
        else { content }
    }
}

private struct FolioLaunchScreen: View {
    @State private var breathe = false
    var body: some View {
        ZStack {
            Image("LibraryRoom").resizable().scaledToFill().ignoresSafeArea()
            LinearGradient(colors: [.black.opacity(0.42), FolioPalette.bg.opacity(0.88), .black.opacity(0.96)], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            RadialGradient(colors: [FolioPalette.gold.opacity(0.20), .clear], center: .center, startRadius: 5, endRadius: 310).ignoresSafeArea()
            VStack(spacing: 18) {
                Image("FolioEmblem").resizable().scaledToFit().frame(width: 142, height: 142)
                    .clipShape(RoundedRectangle(cornerRadius: 27, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 27, style: .continuous).stroke(FolioPalette.gold.opacity(0.38), lineWidth: 1))
                    .shadow(color: FolioPalette.gold.opacity(0.18), radius: 28, x: 0, y: 8).scaleEffect(breathe ? 1.035 : 0.97)
                Text("Folio").font(.system(size: 49, design: .serif)).tracking(-1.5).foregroundStyle(FolioPalette.cream)
                Text("PREPARING YOUR READING SPACE").font(.system(size: 9, weight: .semibold)).tracking(2.1).foregroundStyle(FolioPalette.gold.opacity(0.86))
                ProgressView().tint(FolioPalette.gold).frame(width: 120).padding(.top, 8)
                Text("Gathering your library…").font(.system(size: 11, design: .serif)).foregroundStyle(FolioPalette.cream.opacity(0.52))
            }
        }.onAppear { withAnimation(.easeInOut(duration: 2.2).repeatForever(autoreverses: true)) { breathe = true } }
    }
}
