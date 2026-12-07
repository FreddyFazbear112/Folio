import SwiftUI

/// A deliberately editorial home screen: a quiet private library, not a stats dashboard.
struct FolioHomeExperience: View {
    @EnvironmentObject private var library: LibraryStore
    let onSelect: (Book) -> Void
    let onPlay: (Book) -> Void
    let onSeeLibrary: () -> Void
    let onProfile: () -> Void

    private let parchment = Color(red: 0.94, green: 0.89, blue: 0.78)
    private let brass = Color(red: 0.78, green: 0.61, blue: 0.36)
    private let ink = Color(red: 0.055, green: 0.043, blue: 0.034)
    private let panel = Color(red: 0.12, green: 0.087, blue: 0.061)

    private var readerName: String {
        let saved = UserDefaults.standard.string(forKey: "folio.readerName")?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return saved.isEmpty ? "Reader" : saved
    }

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: .now)
        return hour < 12 ? "A GOOD MORNING TO YOU" : (hour < 18 ? "A QUIET AFTERNOON" : "YOUR EVENING RETREAT")
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 27) {
                masthead
                introduction
                if let book = library.continueReadingBook {
                    continueReading(book)
                } else {
                    firstBookInvitation
                }
                collections
                recentShelf
                footerNote
            }
            .padding(.horizontal, 22)
            .padding(.top, 12)
            .padding(.bottom, 30)
        }
        .background {
            ZStack {
                ink
                Image("LibraryRoom")
                    .resizable()
                    .scaledToFill()
                    .opacity(0.13)
                    .overlay(LinearGradient(colors: [ink.opacity(0.58), ink.opacity(0.92)], startPoint: .top, endPoint: .bottom))
            }
            .ignoresSafeArea()
        }
    }

    private var masthead: some View {
        HStack(alignment: .center) {
            HStack(spacing: 9) {
                Image("FolioEmblem")
                    .resizable()
                    .scaledToFill()
                    .frame(width: 31, height: 31)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(brass.opacity(0.55), lineWidth: 0.7))
                Text("folio")
                    .font(.system(size: 28, weight: .regular, design: .serif))
                    .tracking(-0.7)
                    .foregroundStyle(parchment)
            }
            Spacer()
            Button(action: onProfile) {
                Image(systemName: "person.crop.circle")
                    .font(.system(size: 23, weight: .ultraLight))
                    .foregroundStyle(brass)
                    .frame(width: 42, height: 42)
                    .background(.white.opacity(0.045), in: Circle())
                    .overlay(Circle().stroke(brass.opacity(0.23), lineWidth: 0.8))
            }
            .buttonStyle(.plain)
        }
    }

    private var introduction: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(greeting)
                .font(.system(size: 9, weight: .semibold, design: .rounded))
                .tracking(2.5)
                .foregroundStyle(brass)
            Text("Welcome back,\n\(readerName).")
                .font(.system(size: 37, weight: .regular, design: .serif))
                .tracking(-1.25)
                .lineSpacing(-3)
                .foregroundStyle(parchment)
                .fixedSize(horizontal: false, vertical: true)
            Text("There is always another world waiting.")
                .font(.system(size: 13, weight: .regular, design: .serif))
                .italic()
                .foregroundStyle(parchment.opacity(0.58))
                .padding(.top, 1)
        }
        .padding(.top, 8)
    }

    private func continueReading(_ book: Book) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("PICK UP WHERE YOU LEFT OFF")
                    .font(.system(size: 9, weight: .semibold))
                    .tracking(1.8)
                    .foregroundStyle(brass)
                Spacer()
                Image(systemName: "sparkle")
                    .font(.system(size: 12))
                    .foregroundStyle(brass.opacity(0.8))
            }
            .padding(.bottom, 17)

            HStack(alignment: .center, spacing: 18) {
                Button { onSelect(book) } label: {
                    FolioCoverCard(book: book, width: 112, height: 164)
                        .clipShape(RoundedRectangle(cornerRadius: 5))
                        .overlay(alignment: .leading) {
                            Rectangle().fill(.black.opacity(0.28)).frame(width: 5)
                        }
                        .shadow(color: .black.opacity(0.55), radius: 18, x: 7, y: 13)
                        .rotation3DEffect(.degrees(-8), axis: (x: 0, y: 1, z: 0))
                }
                .buttonStyle(.plain)
                .frame(width: 116, height: 170)

                VStack(alignment: .leading, spacing: 8) {
                    Text("CONTINUE READING")
                        .font(.system(size: 8, weight: .bold))
                        .tracking(1.4)
                        .foregroundStyle(brass.opacity(0.9))
                    Text(book.title)
                        .font(.system(size: 22, weight: .regular, design: .serif))
                        .tracking(-0.35)
                        .foregroundStyle(parchment)
                        .lineLimit(3)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(book.author)
                        .font(.system(size: 11, design: .serif))
                        .foregroundStyle(parchment.opacity(0.58))
                        .lineLimit(1)
                    Spacer(minLength: 3)
                    HStack(spacing: 7) {
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(.white.opacity(0.12))
                                Capsule().fill(brass).frame(width: geo.size.width * book.progressFraction)
                            }
                        }
                        .frame(height: 3)
                        Text("\(book.progressPercent)%")
                            .font(.system(size: 9, weight: .medium, design: .monospaced))
                            .foregroundStyle(parchment.opacity(0.7))
                    }
                    Button {
                        library.markOpened(book)
                        onPlay(book)
                    } label: {
                        HStack(spacing: 9) {
                            Text("Return to your book")
                                .font(.system(size: 11, weight: .semibold, design: .serif))
                            Image(systemName: "arrow.up.right")
                                .font(.system(size: 9, weight: .semibold))
                        }
                        .foregroundStyle(ink)
                        .padding(.horizontal, 13)
                        .frame(height: 35)
                        .background(LinearGradient(colors: [Color(red: 0.88, green: 0.73, blue: 0.49), brass], startPoint: .topLeading, endPoint: .bottomTrailing), in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 4)
            }
        }
        .padding(18)
        .background {
            ZStack {
                RoundedRectangle(cornerRadius: 17).fill(
                    LinearGradient(colors: [Color(red: 0.19, green: 0.13, blue: 0.085), panel], startPoint: .topLeading, endPoint: .bottomTrailing)
                )
                RoundedRectangle(cornerRadius: 17).stroke(brass.opacity(0.25), lineWidth: 0.8)
                RoundedRectangle(cornerRadius: 17).fill(
                    LinearGradient(colors: [.white.opacity(0.045), .clear], startPoint: .topLeading, endPoint: .center)
                )
            }
        }
        .shadow(color: .black.opacity(0.24), radius: 20, x: 0, y: 12)
    }

    private var firstBookInvitation: some View {
        Button(action: onSeeLibrary) {
            ZStack(alignment: .leading) {
                Image("LibraryRoom")
                    .resizable()
                    .scaledToFill()
                    .frame(height: 185)
                    .clipped()
                    .overlay(LinearGradient(colors: [.black.opacity(0.18), .black.opacity(0.78)], startPoint: .top, endPoint: .bottom))
                VStack(alignment: .leading, spacing: 9) {
                    Text("A SHELF OF YOUR OWN")
                        .font(.system(size: 9, weight: .semibold))
                        .tracking(2)
                        .foregroundStyle(brass)
                    Text("Your next favourite\nstory starts here.")
                        .font(.system(size: 25, design: .serif))
                        .foregroundStyle(parchment)
                    Text("ADD YOUR FIRST BOOK  ↗")
                        .font(.system(size: 9, weight: .bold))
                        .tracking(1.3)
                        .foregroundStyle(parchment.opacity(0.75))
                }
                .padding(20)
            }
            .frame(height: 185)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(brass.opacity(0.25), lineWidth: 0.8))
        }
        .buttonStyle(.plain)
    }

    private var collections: some View {
        VStack(alignment: .leading, spacing: 13) {
            sectionHeading("Your collections", trailing: "THE SHELVES")
            HStack(spacing: 9) {
                collectionTile("To Read", count: library.books(for: .toRead).count, symbol: "bookmark", index: "01")
                collectionTile("Reading", count: library.books(for: .reading).count, symbol: "book.open", index: "02")
                collectionTile("Read", count: library.books(for: .finished).count, symbol: "checkmark", index: "03")
            }
        }
    }

    private func collectionTile(_ title: String, count: Int, symbol: String, index: String) -> some View {
        Button(action: onSeeLibrary) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(index)
                        .font(.system(size: 8, weight: .medium, design: .monospaced))
                        .foregroundStyle(brass.opacity(0.72))
                    Spacer()
                    Image(systemName: symbol)
                        .font(.system(size: 14, weight: .light))
                        .foregroundStyle(brass)
                }
                Text(title)
                    .font(.system(size: 15, weight: .regular, design: .serif))
                    .foregroundStyle(parchment)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text("\(count) BOOK\(count == 1 ? "" : "S")")
                    .font(.system(size: 8, weight: .medium))
                    .tracking(1)
                    .foregroundStyle(parchment.opacity(0.48))
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(height: 100)
            .background(LinearGradient(colors: [Color(red: 0.17, green: 0.12, blue: 0.08), panel], startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(brass.opacity(0.17), lineWidth: 0.7))
        }
        .buttonStyle(.plain)
    }

    private var recentShelf: some View {
        VStack(alignment: .leading, spacing: 13) {
            HStack(alignment: .lastTextBaseline) {
                Text("Recently added")
                    .font(.system(size: 23, weight: .regular, design: .serif))
                    .tracking(-0.45)
                    .foregroundStyle(parchment)
                Spacer()
                Button("VIEW LIBRARY  ↗", action: onSeeLibrary)
                    .font(.system(size: 8, weight: .semibold))
                    .tracking(1)
                    .foregroundStyle(brass)
                    .buttonStyle(.plain)
            }

            if library.recentlyAddedBooks.isEmpty {
                Text("The first book you add will find its place here.")
                    .font(.system(size: 12, design: .serif))
                    .italic()
                    .foregroundStyle(parchment.opacity(0.48))
                    .padding(.vertical, 12)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: 17) {
                        ForEach(library.recentlyAddedBooks.prefix(10)) { book in
                            Button { onSelect(book) } label: {
                                VStack(alignment: .leading, spacing: 7) {
                                    FolioCoverCard(book: book, width: 105, height: 151)
                                        .clipShape(RoundedRectangle(cornerRadius: 4))
                                        .overlay(alignment: .leading) {
                                            Rectangle().fill(.black.opacity(0.25)).frame(width: 4)
                                        }
                                        .shadow(color: .black.opacity(0.45), radius: 11, x: 5, y: 8)
                                    Text(book.title)
                                        .font(.system(size: 12, weight: .medium, design: .serif))
                                        .foregroundStyle(parchment)
                                        .lineLimit(1)
                                    Text(book.author)
                                        .font(.system(size: 10, design: .serif))
                                        .foregroundStyle(parchment.opacity(0.48))
                                        .lineLimit(1)
                                }
                                .frame(width: 105, alignment: .leading)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 5)
                    .padding(.horizontal, 2)
                }
            }
        }
    }

    private func sectionHeading(_ title: String, trailing: String) -> some View {
        HStack(alignment: .lastTextBaseline) {
            Text(title)
                .font(.system(size: 23, weight: .regular, design: .serif))
                .tracking(-0.45)
                .foregroundStyle(parchment)
            Spacer()
            Text(trailing)
                .font(.system(size: 8, weight: .semibold))
                .tracking(1.4)
                .foregroundStyle(brass.opacity(0.7))
        }
    }

    private var footerNote: some View {
        HStack(spacing: 8) {
            Image(systemName: "sun.max")
                .font(.system(size: 10, weight: .light))
            Text("MADE FOR THE LOVE OF GETTING LOST IN A STORY")
                .font(.system(size: 8, weight: .medium))
                .tracking(1.25)
        }
        .foregroundStyle(parchment.opacity(0.35))
        .frame(maxWidth: .infinity)
        .padding(.top, 2)
    }
}
