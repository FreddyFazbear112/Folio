import SwiftUI

struct FolioLibraryExperience: View {
    @EnvironmentObject private var library: LibraryStore
    let onSelect: (Book) -> Void
    let onImport: () -> Void

    @State private var section = 0
    @State private var showImportSheet = false
    @State private var shelfFilter: ReadingStatus? = nil
    @State private var format: BookFileFormat = .all
    @State private var query = ""
    @State private var catalogueResults: [CatalogueBook] = []
    @State private var isSearching = false
    @State private var hasSearched = false
    @State private var searchError: String?
    @State private var downloadingIDs: Set<String> = []
    @State private var addedIDs: Set<String> = []
    @FocusState private var searchFocused: Bool

    private var filteredBooks: [Book] {
        library.books.filter { book in
            if let shelfFilter, book.status != shelfFilter { return false }
            if format != .all && book.fileFormat != format { return false }
            guard !query.isEmpty else { return true }
            return book.title.localizedCaseInsensitiveContains(query)
                || book.author.localizedCaseInsensitiveContains(query)
                || (book.isbn?.contains(query) ?? false)
        }
        .sorted { $0.addedAt > $1.addedAt }
    }

    var body: some View {
        ZStack {
            FolioAtmosphere()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 22) {
                    header
                    modeSelector
                    if section == 0 {
                        shelfContent
                    } else {
                        catalogueContent
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
                .padding(.bottom, 30)
                .frame(maxWidth: 520)
                .frame(maxWidth: .infinity)
            }
        }
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showImportSheet) { FolioImportModal() }
        .onChange(of: query) { _, value in
            if section == 1 {
                Task { await searchCatalogue(value) }
            }
        }
    }

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 5) {
                Text(section == 0 ? "YOUR PERSONAL COLLECTION" : "THE WORLD OF BOOKS")
                    .font(.system(size: 8, weight: .semibold))
                    .tracking(2.1)
                    .foregroundStyle(FolioPalette.gold)
                Text(section == 0 ? "Your library" : "Discover")
                    .font(.system(size: 34, weight: .regular, design: .serif))
                    .tracking(-0.9)
                    .foregroundStyle(FolioPalette.cream)
            }
            Spacer()
            Button {
                showImportSheet = true
                onImport()
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(FolioPalette.gold)
                    .frame(width: 43, height: 43)
                    .background(FolioPalette.cardElevated, in: Circle())
                    .overlay(Circle().stroke(FolioPalette.gold.opacity(0.25), lineWidth: 0.8))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Import a book")
        }
    }

    private var modeSelector: some View {
        HStack(spacing: 4) {
            modeButton("My shelves", index: 0, icon: "books.vertical")
            modeButton("Find books", index: 1, icon: "sparkle.magnifyingglass")
        }
        .padding(4)
        .background(.black.opacity(0.28), in: Capsule())
        .overlay(Capsule().stroke(FolioPalette.gold.opacity(0.17), lineWidth: 0.8))
    }

    private func modeButton(_ title: String, index: Int, icon: String) -> some View {
        Button {
            if section != index {
                query = ""
                catalogueResults = []
                hasSearched = false
                searchError = nil
            }
            withAnimation(.easeInOut(duration: 0.22)) { section = index }
            searchFocused = false
        } label: {
            HStack(spacing: 7) {
                Image(systemName: icon).font(.system(size: 11))
                Text(title).font(.system(size: 12, weight: .semibold, design: .serif))
            }
            .foregroundStyle(section == index ? Color(red: 0.13, green: 0.085, blue: 0.05) : FolioPalette.muted)
            .frame(maxWidth: .infinity)
            .frame(height: 39)
            .background {
                if section == index {
                    Capsule().fill(LinearGradient(colors: [Color(red: 0.91, green: 0.77, blue: 0.56), FolioPalette.gold], startPoint: .topLeading, endPoint: .bottomTrailing))
                }
            }
        }
        .buttonStyle(.plain)
    }

    private var searchField: some View {
        HStack(spacing: 11) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 15, weight: .light))
                .foregroundStyle(FolioPalette.gold)
            TextField(section == 0 ? "Search your own books…" : "Search title, author, subject or ISBN…", text: $query)
                .font(.system(size: 14, design: .serif))
                .foregroundStyle(FolioPalette.cream)
                .tint(FolioPalette.gold)
                .focused($searchFocused)
                .submitLabel(.search)
                .autocorrectionDisabled()
            if !query.isEmpty {
                Button {
                    query = ""
                    catalogueResults = []
                    hasSearched = false
                } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(FolioPalette.muted)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 15)
        .frame(height: 49)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
        .folioGlassSurface(cornerRadius: 13)
        .overlay(RoundedRectangle(cornerRadius: 13, style: .continuous).stroke(FolioPalette.gold.opacity(0.19), lineWidth: 0.8))
    }

    private var shelfContent: some View {
        VStack(alignment: .leading, spacing: 15) {
            searchField
            HStack(spacing: 8) {
                filterChip("All", selected: shelfFilter == nil) { shelfFilter = nil }
                ForEach(ReadingStatus.allCases) { status in
                    filterChip(status.rawValue, selected: shelfFilter == status) { shelfFilter = status }
                }
            }
            HStack {
                Text("\(filteredBooks.count) BOOKS")
                    .font(.system(size: 8, weight: .semibold)).tracking(1.7)
                    .foregroundStyle(FolioPalette.muted)
                Spacer()
                Menu {
                    ForEach(BookFileFormat.allCases) { item in
                        Button(item.rawValue) { format = item }
                    }
                } label: {
                    HStack(spacing: 5) {
                        Text(format == .all ? "All formats" : format.rawValue)
                        Image(systemName: "chevron.down")
                    }
                    .font(.system(size: 10, weight: .medium, design: .serif))
                    .foregroundStyle(FolioPalette.gold)
                }
            }
            if filteredBooks.isEmpty {
                emptyState(
                    title: query.isEmpty ? "A shelf waiting for stories." : "No books found.",
                    subtitle: query.isEmpty ? "Import a digital edition or discover a title online." : "Try another title, author or format.",
                    symbol: "books.vertical"
                )
            } else {
                LazyVStack(spacing: 11) {
                    ForEach(filteredBooks) { book in
                        shelfRow(book)
                    }
                }
            }
        }
    }

    private func shelfRow(_ book: Book) -> some View {
        HStack(spacing: 14) {
            Button { onSelect(book) } label: {
                FolioCoverCard(book: book, width: 65, height: 94)
                    .clipShape(RoundedRectangle(cornerRadius: 4))
                    .overlay(alignment: .leading) { Rectangle().fill(.black.opacity(0.28)).frame(width: 4) }
                    .shadow(color: .black.opacity(0.4), radius: 9, x: 4, y: 7)
            }
            .buttonStyle(.plain)
            VStack(alignment: .leading, spacing: 5) {
                Text(book.title)
                    .font(.system(size: 16, weight: .regular, design: .serif))
                    .foregroundStyle(FolioPalette.cream)
                    .lineLimit(2)
                Text(book.author)
                    .font(.system(size: 11, design: .serif))
                    .foregroundStyle(FolioPalette.muted)
                    .lineLimit(1)
                HStack(spacing: 6) {
                    Circle().fill(statusColor(book.status)).frame(width: 5, height: 5)
                    Text(book.status.rawValue.uppercased())
                        .font(.system(size: 8, weight: .semibold)).tracking(1)
                        .foregroundStyle(statusColor(book.status))
                    if book.digitalFileName != nil {
                        Text("· \(book.fileFormat.rawValue)")
                            .font(.system(size: 8, weight: .medium)).foregroundStyle(FolioPalette.muted)
                    }
                }
                if book.progressPercent > 0 {
                    HStack(spacing: 7) {
                        GeometryReader { proxy in
                            ZStack(alignment: .leading) {
                                Capsule().fill(.white.opacity(0.10))
                                Capsule().fill(FolioPalette.gold).frame(width: proxy.size.width * book.progressFraction)
                            }
                        }.frame(height: 3)
                        Text("\(book.progressPercent)%").font(.system(size: 8, design: .monospaced)).foregroundStyle(FolioPalette.muted)
                    }.padding(.top, 2)
                }
            }
            Spacer(minLength: 0)
            Menu {
                Button { library.toggleFavorite(book) } label: {
                    Label(book.isFavorite ? "Remove favourite" : "Add to favourites", systemImage: "heart")
                }
                ForEach(ReadingStatus.allCases) { status in
                    Button("Move to \(status.rawValue)") { library.update(book, status: status) }
                }
                Button(role: .destructive) { library.remove(book) } label: {
                    Label("Remove from library", systemImage: "trash")
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 14))
                    .foregroundStyle(FolioPalette.muted)
                    .frame(width: 32, height: 42)
            }
        }
        .padding(11)
        .background(LinearGradient(colors: [Color(red: 0.15, green: 0.11, blue: 0.08), FolioPalette.card], startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 13))
        .overlay(RoundedRectangle(cornerRadius: 13).stroke(FolioPalette.gold.opacity(0.13), lineWidth: 0.7))
    }

    private var catalogueContent: some View {
        VStack(alignment: .leading, spacing: 16) {
            searchField
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("SEARCH THE CATALOGUE")
                        .font(.system(size: 8, weight: .semibold)).tracking(1.7).foregroundStyle(FolioPalette.gold)
                    Text("Find your next read.")
                        .font(.system(size: 22, design: .serif)).foregroundStyle(FolioPalette.cream)
                }
                Spacer()
                Image(systemName: "books.vertical.fill")
                    .font(.system(size: 22, weight: .ultraLight)).foregroundStyle(FolioPalette.gold.opacity(0.7))
            }
            HStack(spacing: 7) {
                sourcePill("Open Library")
                sourcePill("Project Gutenberg")
            }
            if isSearching {
                HStack(spacing: 11) {
                    ProgressView().tint(FolioPalette.gold)
                    Text("Turning pages across the catalogue…")
                        .font(.system(size: 12, design: .serif)).foregroundStyle(FolioPalette.muted)
                }
                .frame(maxWidth: .infinity).padding(.vertical, 30)
            } else if let searchError {
                emptyState(title: "The catalogue is out of reach.", subtitle: searchError, symbol: "wifi.exclamationmark")
            } else if catalogueResults.isEmpty {
                emptyState(
                    title: hasSearched ? "No titles found." : "A world of books awaits.",
                    subtitle: hasSearched ? "Try a different title or author." : "Search by title, author or subject. Public-domain editions may be available to read in Folio.",
                    symbol: "sparkle.magnifyingglass"
                )
            } else {
                HStack {
                    Text("\(catalogueResults.count) MATCHES")
                        .font(.system(size: 8, weight: .semibold)).tracking(1.7).foregroundStyle(FolioPalette.muted)
                    Spacer()
                    Text("BOOK CATALOGUE")
                        .font(.system(size: 8, weight: .medium)).tracking(1.2).foregroundStyle(FolioPalette.gold.opacity(0.75))
                }
                LazyVStack(spacing: 12) {
                    ForEach(catalogueResults) { item in
                        catalogueRow(item)
                    }
                }
            }
        }
    }

    private func catalogueRow(_ item: CatalogueBook) -> some View {
        HStack(alignment: .center, spacing: 13) {
            AsyncImage(url: item.coverURL.flatMap(URL.init(string:))) { phase in
                if case .success(let image) = phase {
                    image.resizable().scaledToFill()
                } else {
                    ZStack {
                        Color(red: 0.20, green: 0.15, blue: 0.10)
                        Image(systemName: "book.closed").font(.system(size: 22, weight: .ultraLight)).foregroundStyle(FolioPalette.gold)
                    }
                }
            }
            .frame(width: 67, height: 98)
            .clipShape(RoundedRectangle(cornerRadius: 4))
            .overlay(alignment: .leading) { Rectangle().fill(.black.opacity(0.25)).frame(width: 4) }
            VStack(alignment: .leading, spacing: 5) {
                Text(item.title)
                    .font(.system(size: 15, weight: .regular, design: .serif))
                    .foregroundStyle(FolioPalette.cream)
                    .lineLimit(2)
                Text(item.author)
                    .font(.system(size: 10, design: .serif)).foregroundStyle(FolioPalette.muted).lineLimit(2)
                if let year = item.publicationYear {
                    Text("FIRST PUBLISHED · \(year)")
                        .font(.system(size: 7, weight: .medium)).tracking(0.8).foregroundStyle(FolioPalette.muted.opacity(0.85))
                }
                Text(item.sourceLabel)
                    .font(.system(size: 8, weight: .medium, design: .serif))
                    .foregroundStyle(item.canReadNow ? Color(red: 0.65, green: 0.78, blue: 0.60) : FolioPalette.gold.opacity(0.8))
                    .lineLimit(1)
                Spacer(minLength: 1)
                HStack(spacing: 7) {
                    Button {
                        addToShelf(item)
                    } label: {
                        Text(isInShelf(item) ? "On your shelf" : "Add to shelf")
                            .font(.system(size: 9, weight: .semibold, design: .serif))
                            .foregroundStyle(isInShelf(item) ? FolioPalette.gold : Color.black)
                            .padding(.horizontal, 11).frame(height: 28)
                            .background(isInShelf(item) ? FolioPalette.gold.opacity(0.12) : FolioPalette.gold, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .disabled(isInShelf(item))
                    if item.canReadNow {
                        Button {
                            Task { await downloadEdition(item) }
                        } label: {
                            if downloadingIDs.contains(item.id) {
                                ProgressView().tint(FolioPalette.gold)
                            } else {
                                Image(systemName: "arrow.down.to.line")
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(FolioPalette.gold)
                                    .frame(width: 28, height: 28)
                                    .background(FolioPalette.gold.opacity(0.12), in: Circle())
                            }
                        }
                        .buttonStyle(.plain)
                        .disabled(downloadingIDs.contains(item.id))
                        .accessibilityLabel("Download free edition")
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .padding(11)
        .frame(minHeight: 122)
        .background(LinearGradient(colors: [Color(red: 0.15, green: 0.11, blue: 0.08), FolioPalette.card], startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 13))
        .overlay(RoundedRectangle(cornerRadius: 13).stroke(FolioPalette.gold.opacity(0.13), lineWidth: 0.7))
    }

    private func sourcePill(_ title: String) -> some View {
        HStack(spacing: 5) {
            Circle().fill(FolioPalette.gold).frame(width: 4, height: 4)
            Text(title).font(.system(size: 8, weight: .medium, design: .serif)).foregroundStyle(FolioPalette.muted)
        }
        .padding(.horizontal, 9).padding(.vertical, 6)
        .background(.white.opacity(0.045), in: Capsule())
    }

    private func emptyState(title: String, subtitle: String, symbol: String) -> some View {
        VStack(spacing: 11) {
            Image(systemName: symbol)
                .font(.system(size: 29, weight: .ultraLight))
                .foregroundStyle(FolioPalette.gold.opacity(0.85))
            Text(title).font(.system(size: 20, design: .serif)).foregroundStyle(FolioPalette.cream).multilineTextAlignment(.center)
            Text(subtitle).font(.system(size: 11, design: .serif)).foregroundStyle(FolioPalette.muted).multilineTextAlignment(.center).lineSpacing(3)
        }
        .frame(maxWidth: .infinity).padding(.horizontal, 22).padding(.vertical, 36)
        .background(FolioPalette.card.opacity(0.72), in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(FolioPalette.gold.opacity(0.13), lineWidth: 0.7))
    }

    private func filterChip(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(.system(size: 9, weight: .medium, design: .serif))
                .foregroundStyle(selected ? Color.black : FolioPalette.muted)
                .padding(.horizontal, 11).padding(.vertical, 8)
                .background(selected ? FolioPalette.gold : FolioPalette.card, in: Capsule())
        }
        .buttonStyle(.plain)
    }

    private func statusColor(_ status: ReadingStatus) -> Color {
        switch status {
        case .toRead: return Color(red: 0.75, green: 0.68, blue: 0.52)
        case .reading: return FolioPalette.gold
        case .finished: return Color(red: 0.60, green: 0.75, blue: 0.58)
        }
    }

    private func isInShelf(_ item: CatalogueBook) -> Bool {
        addedIDs.contains(item.id) || library.books.contains {
            if let isbn = item.isbn, let existing = $0.isbn { return isbn == existing }
            return $0.title.localizedCaseInsensitiveCompare(item.title) == .orderedSame
                && $0.author.localizedCaseInsensitiveCompare(item.author) == .orderedSame
        }
    }

    private func addToShelf(_ item: CatalogueBook) {
        if let id = library.add(title: item.title, author: item.author, status: .toRead, coverURL: item.coverURL, isbn: item.isbn) {
            addedIDs.insert(item.id)
            SoundEffects.softTap()
        }
    }

    @MainActor
    private func downloadEdition(_ item: CatalogueBook) async {
        guard let id = library.add(title: item.title, author: item.author, status: .toRead, coverURL: item.coverURL, isbn: item.isbn),
              let base = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else { return }
        downloadingIDs.insert(item.id)
        defer { downloadingIDs.remove(item.id) }
        let safeName = String(item.title.lowercased().map { character in character.isLetter || character.isNumber ? String(character) : "-" }.joined().prefix(42))
        let destination = base.appendingPathComponent("Folio-\(safeName)-\(UUID().uuidString.prefix(6))")
        do {
            if let fileName = try await BookLookupService().download(item, to: destination),
               let book = library.books.first(where: { $0.id == id }) {
                library.attachDigitalCopy(book, fileName: fileName)
                addedIDs.insert(item.id)
            }
        } catch {
            searchError = "The free edition couldn't be downloaded. You can still keep the book on your shelf."
        }
    }

    @MainActor
    private func searchCatalogue(_ raw: String) async {
        let term = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard term.count >= 2 else {
            catalogueResults = []
            hasSearched = false
            searchError = nil
            isSearching = false
            return
        }
        try? await Task.sleep(nanoseconds: 450_000_000)
        guard term == query.trimmingCharacters(in: .whitespacesAndNewlines), section == 1 else { return }
        isSearching = true
        searchError = nil
        defer {
            if term == query.trimmingCharacters(in: .whitespacesAndNewlines) {
                isSearching = false
            }
        }
        do {
            let results: [CatalogueBook]
            if BookLookupService.isValidISBN(term), let match = try await BookLookupService().lookup(isbn: term) {
                results = [match]
            } else {
                results = try await BookLookupService().searchCatalogue(query: term)
            }
            guard term == query.trimmingCharacters(in: .whitespacesAndNewlines), section == 1 else { return }
            catalogueResults = results
            hasSearched = true
        } catch {
            guard term == query.trimmingCharacters(in: .whitespacesAndNewlines), section == 1 else { return }
            searchError = "Check your connection and try again."
            catalogueResults = []
        }
    }
}
