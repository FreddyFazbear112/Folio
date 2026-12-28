import SwiftUI

/// Folio's home screen follows the warm, cinematic library direction from the approved references.
struct FolioHomeExperience: View {
    @EnvironmentObject private var library: LibraryStore
    @State private var hasAppeared = false

    let onSelect: (Book) -> Void
    let onPlay: (Book) -> Void
    let onSeeLibrary: () -> Void
    let onProfile: () -> Void

    private let cream = Color(red: 0.96, green: 0.91, blue: 0.82)
    private let gold = Color(red: 0.88, green: 0.69, blue: 0.45)
    private let ink = Color(red: 0.045, green: 0.035, blue: 0.03)
    private let panel = Color(red: 0.12, green: 0.095, blue: 0.08)

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: .now)
        let word = hour < 12 ? "morning" : (hour < 18 ? "afternoon" : "evening")
        let name = UserDefaults.standard.string(forKey: "folio.readerName")?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return "Good \(word),\n\(name.isEmpty ? "Reader" : name) 👋"
    }

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Image("LibraryRoom")
                    .resizable()
                    .scaledToFill()
                    .frame(width: geometry.size.width, height: geometry.size.height)
                    .clipped()
                    .ignoresSafeArea()
                LinearGradient(colors: [ink.opacity(0.45), ink.opacity(0.76), ink.opacity(0.94)], startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 22) {
                        masthead
                            .entrance(visible: hasAppeared, delay: 0.02)
                        Text(greeting)
                            .font(.system(size: 27, weight: .regular, design: .serif))
                            .lineSpacing(0)
                            .foregroundStyle(cream)
                            .padding(.top, -7)
                            .entrance(visible: hasAppeared, delay: 0.07)

                        if let book = library.continueReadingBook {
                            continueCard(book)
                                .entrance(visible: hasAppeared, delay: 0.13)
                        } else {
                            emptyContinueCard
                                .entrance(visible: hasAppeared, delay: 0.13)
                        }

                        sectionHeader("Your Library", action: onSeeLibrary)
                            .entrance(visible: hasAppeared, delay: 0.18)
                        HStack(spacing: 9) {
                            statTile("book.closed.fill", "All Books", library.books.count)
                            statTile("star.fill", "Favorites", library.favoriteBooks.count)
                            statTile("clock.arrow.circlepath", "Recently\nRead", library.recentlyReadBooks.count)
                        }
                        .entrance(visible: hasAppeared, delay: 0.23)

                        if !library.recentlyAddedBooks.isEmpty {
                            sectionHeader("Recently Added", action: onSeeLibrary)
                                .entrance(visible: hasAppeared, delay: 0.28)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(alignment: .top, spacing: 13) {
                                    ForEach(Array(library.recentlyAddedBooks.prefix(10).enumerated()), id: \.element.id) { index, book in
                                        Button {
                                            SoundEffects.softTap()
                                            onSelect(book)
                                        } label: {
                                            VStack(alignment: .leading, spacing: 7) {
                                                FolioCoverCard(book: book, width: 108, height: 151)
                                                    .clipShape(RoundedRectangle(cornerRadius: 6))
                                                    .overlay(alignment: .leading) {
                                                        Rectangle().fill(.black.opacity(0.27)).frame(width: 4)
                                                    }
                                                    .overlay(alignment: .topTrailing) {
                                                        Image(systemName: "sparkle")
                                                            .font(.system(size: 10, weight: .bold))
                                                            .foregroundStyle(.white.opacity(0.85))
                                                            .padding(7)
                                                            .shadow(color: .black.opacity(0.7), radius: 5)
                                                    }
                                                    .shadow(color: .black.opacity(0.48), radius: 13, x: 4, y: 8)
                                                Text(book.title)
                                                    .font(.system(size: 12, weight: .medium, design: .serif))
                                                    .foregroundStyle(cream).lineLimit(1)
                                                Text(book.author)
                                                    .font(.system(size: 10, design: .serif))
                                                    .foregroundStyle(cream.opacity(0.58)).lineLimit(1)
                                            }
                                            .frame(width: 108, alignment: .leading)
                                        }
                                        .buttonStyle(FolioShelfPressStyle())
                                        .rotationEffect(.degrees(hasAppeared ? 0 : (index.isMultiple(of: 2) ? -3 : 3)))
                                        .offset(y: hasAppeared ? 0 : 13)
                                        .animation(.spring(response: 0.48, dampingFraction: 0.68).delay(0.30 + Double(index) * 0.035), value: hasAppeared)
                                    }
                                }
                                .padding(.vertical, 7)
                                .padding(.horizontal, 2)
                            }
                            .entrance(visible: hasAppeared, delay: 0.29)
                        }

                        HStack(spacing: 8) {
                            Image(systemName: "sparkle").font(.system(size: 9))
                            Text("READ. EXPLORE. BELONG.")
                                .font(.system(size: 8, weight: .medium)).tracking(2.2)
                            Image(systemName: "sparkle").font(.system(size: 9))
                        }
                        .foregroundStyle(cream.opacity(0.38))
                        .frame(maxWidth: .infinity)
                        .padding(.top, 5)
                        .padding(.bottom, 22)
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 8)
                    .padding(.bottom, 28)
                    .frame(maxWidth: min(geometry.size.width, 520), alignment: .leading)
                    .frame(maxWidth: .infinity, alignment: .center)
                }
                .frame(width: geometry.size.width, height: geometry.size.height)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .preferredColorScheme(.dark)
        .onAppear {
            withAnimation(.spring(response: 0.62, dampingFraction: 0.82).delay(0.04)) {
                hasAppeared = true
            }
        }
    }

    private var masthead: some View {
        HStack {
            VStack(alignment: .leading, spacing: 1) {
                Text("Folio")
                    .font(.system(size: 35, weight: .regular, design: .serif))
                    .tracking(-1.2)
                    .foregroundStyle(cream)
                Text("YOUR PERSONAL READING SPACE")
                    .font(.system(size: 7, weight: .semibold))
                    .tracking(2.0)
                    .foregroundStyle(gold.opacity(0.72))
            }
            Spacer()
            Button(action: onProfile) {
                Image(systemName: "person.crop.circle")
                    .font(.system(size: 22, weight: .light))
                    .foregroundStyle(gold)
                    .frame(width: 42, height: 42)
                    .background(.ultraThinMaterial, in: Circle())
                    .overlay(Circle().strokeBorder(.white.opacity(0.17), lineWidth: 0.8))
            }
            .buttonStyle(FolioShelfPressStyle())
        }
    }

    private func continueCard(_ book: Book) -> some View {
        HStack(spacing: 13) {
            Button {
                SoundEffects.softTap()
                onSelect(book)
            } label: {
                FolioCoverCard(book: book, width: 66, height: 96)
                    .clipShape(RoundedRectangle(cornerRadius: 5))
                    .shadow(color: .black.opacity(0.45), radius: 10, x: 3, y: 6)
            }
            .buttonStyle(FolioShelfPressStyle())

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 5) {
                    Circle().fill(Color(red: 0.63, green: 0.79, blue: 0.57)).frame(width: 5, height: 5)
                    Text("CONTINUE READING")
                        .font(.system(size: 9, weight: .bold, design: .rounded))
                        .tracking(1.0)
                        .foregroundStyle(gold)
                }
                Text(book.title)
                    .font(.system(size: 17, design: .serif))
                    .foregroundStyle(cream).lineLimit(1)
                Text(book.author)
                    .font(.system(size: 11, design: .serif))
                    .foregroundStyle(cream.opacity(0.66)).lineLimit(1)
                Text(book.timeLeftLabel)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(cream.opacity(0.58))
                if book.totalPages ?? 0 > 0 {
                    GeometryReader { proxy in
                        ZStack(alignment: .leading) {
                            Capsule().fill(.white.opacity(0.10))
                            Capsule()
                                .fill(LinearGradient(colors: [gold.opacity(0.72), Color(red: 0.98, green: 0.83, blue: 0.61)], startPoint: .leading, endPoint: .trailing))
                                .frame(width: max(4, proxy.size.width * book.progressFraction))
                        }
                    }
                    .frame(height: 3)
                    .padding(.top, 3)
                }
            }

            Spacer(minLength: 0)
            Button {
                SoundEffects.softTap()
                library.markOpened(book)
                onPlay(book)
            } label: {
                Image(systemName: "play.fill")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(ink)
                    .frame(width: 40, height: 40)
                    .background(
                        LinearGradient(colors: [Color(red: 0.99, green: 0.84, blue: 0.62), gold], startPoint: .topLeading, endPoint: .bottomTrailing),
                        in: Circle()
                    )
                    .overlay(Circle().strokeBorder(.white.opacity(0.35), lineWidth: 0.8))
                    .shadow(color: gold.opacity(0.23), radius: 9, x: 0, y: 3)
            }
            .buttonStyle(FolioShelfPressStyle())
            .accessibilityLabel("Continue reading \(book.title)")
        }
        .padding(13)
        .background {
            RoundedRectangle(cornerRadius: 18)
                .fill(.ultraThinMaterial)
                .environment(\.colorScheme, .dark)
            RoundedRectangle(cornerRadius: 18)
                .fill(LinearGradient(colors: [Color(red: 0.22, green: 0.16, blue: 0.12).opacity(0.78), panel.opacity(0.93)], startPoint: .topLeading, endPoint: .bottomTrailing))
            RoundedRectangle(cornerRadius: 18)
                .strokeBorder(LinearGradient(colors: [.white.opacity(0.22), gold.opacity(0.16), .white.opacity(0.06)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 0.9)
        }
        .shadow(color: .black.opacity(0.30), radius: 18, x: 0, y: 10)
    }

    private var emptyContinueCard: some View {
        Button(action: onSeeLibrary) {
            HStack(spacing: 14) {
                Image(systemName: "book.closed")
                    .font(.system(size: 28, weight: .ultraLight))
                    .foregroundStyle(gold)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Your next chapter awaits")
                        .font(.system(size: 17, design: .serif)).foregroundStyle(cream)
                    Text("Add a book to begin reading")
                        .font(.system(size: 11, design: .serif)).foregroundStyle(cream.opacity(0.6))
                }
                Spacer()
                Image(systemName: "arrow.right").foregroundStyle(gold)
            }
            .padding(17)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(gold.opacity(0.2), lineWidth: 0.8))
        }
        .buttonStyle(FolioShelfPressStyle())
    }

    private func sectionHeader(_ title: String, action: @escaping () -> Void) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title).font(.system(size: 21, design: .serif)).foregroundStyle(cream)
            Spacer()
            Button("See all ›", action: action)
                .font(.system(size: 11, design: .serif))
                .foregroundStyle(gold)
        }
    }

    private func statTile(_ symbol: String, _ title: String, _ count: Int) -> some View {
        Button(action: onSeeLibrary) {
            VStack(spacing: 8) {
                Image(systemName: symbol)
                    .font(.system(size: 20, weight: .regular))
                    .foregroundStyle(gold)
                    .symbolEffect(.bounce, value: hasAppeared)
                Text(title)
                    .font(.system(size: 11, design: .serif))
                    .foregroundStyle(cream)
                    .multilineTextAlignment(.center).lineLimit(2)
                Text("(\(count))")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(cream.opacity(0.65))
                    .contentTransition(.numericText())
            }
            .frame(maxWidth: .infinity).frame(height: 104)
            .background {
                RoundedRectangle(cornerRadius: 15)
                    .fill(.ultraThinMaterial)
                    .environment(\.colorScheme, .dark)
                RoundedRectangle(cornerRadius: 15).fill(panel.opacity(0.64))
            }
            .overlay(RoundedRectangle(cornerRadius: 15).strokeBorder(.white.opacity(0.12), lineWidth: 0.8))
            .shadow(color: .black.opacity(0.16), radius: 12, x: 0, y: 7)
        }
        .buttonStyle(FolioShelfPressStyle())
    }
}

private struct FolioShelfPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.955 : 1)
            .animation(.spring(response: 0.27, dampingFraction: 0.54), value: configuration.isPressed)
    }
}

private extension View {
    func entrance(visible: Bool, delay: Double) -> some View {
        self
            .opacity(visible ? 1 : 0)
            .offset(y: visible ? 0 : 18)
            .scaleEffect(visible ? 1 : 0.985)
            .animation(.spring(response: 0.58, dampingFraction: 0.82).delay(delay), value: visible)
    }
}
