import SwiftUI

/// Folio's home screen follows the warm, cinematic library direction from the approved references.
struct FolioHomeExperience: View {
    @EnvironmentObject private var library: LibraryStore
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
                    Text(greeting)
                        .font(.system(size: 26, weight: .regular, design: .serif))
                        .lineSpacing(0)
                        .foregroundStyle(cream)
                        .padding(.top, -7)
                    if let book = library.continueReadingBook {
                        continueCard(book)
                    } else {
                        emptyContinueCard
                    }
                    sectionHeader("Your Library", action: onSeeLibrary)
                    HStack(spacing: 9) {
                        statTile("book.closed.fill", "All Books", library.books.count)
                        statTile("star.fill", "Favorites", library.favoriteBooks.count)
                        statTile("clock.arrow.circlepath", "Recently\nRead", library.recentlyReadBooks.count)
                    }
                    if !library.recentlyAddedBooks.isEmpty {
                        sectionHeader("Recently Added", action: onSeeLibrary)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(alignment: .top, spacing: 12) {
                                ForEach(library.recentlyAddedBooks.prefix(10)) { book in
                                    Button { onSelect(book) } label: {
                                        VStack(alignment: .leading, spacing: 6) {
                                            FolioCoverCard(book: book, width: 104, height: 151)
                                                .clipShape(RoundedRectangle(cornerRadius: 5))
                                                .overlay(alignment: .leading) { Rectangle().fill(.black.opacity(0.25)).frame(width: 4) }
                                                .shadow(color: .black.opacity(0.45), radius: 12, x: 4, y: 8)
                                            Text(book.title).font(.system(size: 12, design: .serif)).foregroundStyle(cream).lineLimit(1)
                                            Text(book.author).font(.system(size: 10, design: .serif)).foregroundStyle(cream.opacity(0.58)).lineLimit(1)
                                        }.frame(width: 104, alignment: .leading)
                                    }.buttonStyle(.plain)
                                }
                            }.padding(.vertical, 4)
                        }
                    }
                    Text("READ. EXPLORE. BELONG.")
                        .font(.system(size: 8, weight: .medium)).tracking(2.2)
                        .foregroundStyle(cream.opacity(0.35))
                        .frame(maxWidth: .infinity).padding(.top, 4).padding(.bottom, 22)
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
    }

    private var masthead: some View {
        HStack {
            Text("Folio").font(.system(size: 34, design: .serif)).tracking(-1.1).foregroundStyle(cream)
            Spacer()
            Button(action: onProfile) {
                Image(systemName: "person.crop.circle").font(.system(size: 23, weight: .light))
                    .foregroundStyle(gold).frame(width: 40, height: 40)
                    .background(.black.opacity(0.25), in: Circle())
            }.buttonStyle(.plain)
        }
    }

    private func continueCard(_ book: Book) -> some View {
        HStack(spacing: 13) {
            Button { onSelect(book) } label: {
                FolioCoverCard(book: book, width: 66, height: 96)
                    .clipShape(RoundedRectangle(cornerRadius: 5))
                    .shadow(color: .black.opacity(0.45), radius: 10, x: 3, y: 6)
            }.buttonStyle(.plain)
            VStack(alignment: .leading, spacing: 4) {
                Text("Continue Reading").font(.system(size: 11, weight: .semibold, design: .serif)).foregroundStyle(gold)
                Text(book.title).font(.system(size: 17, design: .serif)).foregroundStyle(cream).lineLimit(1)
                Text(book.author).font(.system(size: 11, design: .serif)).foregroundStyle(cream.opacity(0.66)).lineLimit(1)
                Text(book.timeLeftLabel).font(.system(size: 10)).foregroundStyle(cream.opacity(0.58))
            }
            Spacer(minLength: 0)
            Button { library.markOpened(book); onPlay(book) } label: {
                Image(systemName: "play.fill").font(.system(size: 13, weight: .bold))
                    .foregroundStyle(ink).frame(width: 38, height: 38)
                    .background(LinearGradient(colors: [Color(red: 0.98, green: 0.81, blue: 0.58), gold], startPoint: .top, endPoint: .bottom), in: Circle())
            }.buttonStyle(.plain)
        }
        .padding(13)
        .background {
            RoundedRectangle(cornerRadius: 17).fill(.ultraThinMaterial).environment(\.colorScheme, .dark)
            RoundedRectangle(cornerRadius: 17).fill(LinearGradient(colors: [Color(red: 0.22, green: 0.16, blue: 0.12).opacity(0.88), panel.opacity(0.95)], startPoint: .topLeading, endPoint: .bottomTrailing))
            RoundedRectangle(cornerRadius: 17).stroke(.white.opacity(0.16), lineWidth: 0.8)
        }
        .shadow(color: .black.opacity(0.28), radius: 16, x: 0, y: 9)
    }

    private var emptyContinueCard: some View {
        Button(action: onSeeLibrary) {
            HStack(spacing: 14) {
                Image(systemName: "book.closed").font(.system(size: 28, weight: .ultraLight)).foregroundStyle(gold)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Your next chapter awaits").font(.system(size: 17, design: .serif)).foregroundStyle(cream)
                    Text("Add a book to begin reading").font(.system(size: 11, design: .serif)).foregroundStyle(cream.opacity(0.6))
                }
                Spacer()
                Image(systemName: "arrow.right").foregroundStyle(gold)
            }.padding(17).background(panel.opacity(0.92), in: RoundedRectangle(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(gold.opacity(0.2), lineWidth: 0.8))
        }.buttonStyle(.plain)
    }

    private func sectionHeader(_ title: String, action: @escaping () -> Void) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title).font(.system(size: 21, design: .serif)).foregroundStyle(cream)
            Spacer()
            Button("See all ›", action: action).font(.system(size: 11, design: .serif)).foregroundStyle(gold)
        }
    }

    private func statTile(_ symbol: String, _ title: String, _ count: Int) -> some View {
        Button(action: onSeeLibrary) {
            VStack(spacing: 8) {
                Image(systemName: symbol).font(.system(size: 20, weight: .regular)).foregroundStyle(gold)
                Text(title).font(.system(size: 11, design: .serif)).foregroundStyle(cream).multilineTextAlignment(.center).lineLimit(2)
                Text("(\(count))").font(.system(size: 10)).foregroundStyle(cream.opacity(0.65))
            }
            .frame(maxWidth: .infinity).frame(height: 104)
            .background(panel.opacity(0.92), in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(.white.opacity(0.08), lineWidth: 0.8))
        }.buttonStyle(.plain)
    }
}
