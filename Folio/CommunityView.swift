import SwiftUI

/// Discovery uses the same book catalogue as shelf search, presented as editorial shelves.
struct CommunityView: View {
    @State private var selectedGenre = "Fantasy"
    @State private var results: [CatalogueBook] = []
    @State private var loading = false
    @State private var errorText: String?
    @State private var showReadingRoom = false
    var body: some View {
        ZStack {
            FolioAtmosphere(strength: 0.20)
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("A WORLD OF STORIES").font(.system(size: 8, weight: .semibold)).tracking(2).foregroundStyle(FolioPalette.gold)
                            Text("Discover").font(.system(size: 34, design: .serif)).foregroundStyle(FolioPalette.cream)
                        }
                        Spacer()
                        Button { showReadingRoom = true } label: {
                            Image(systemName: "text.book.closed").font(.system(size: 19)).foregroundStyle(FolioPalette.gold)
                                .frame(width: 42, height: 42).background(FolioPalette.card, in: Circle())
                        }.buttonStyle(.plain)
                    }
                    ZStack(alignment: .bottomLeading) {
                        Image("LibraryRoom").resizable().scaledToFill().frame(height: 205).clipped()
                            .overlay(LinearGradient(colors: [.clear, .black.opacity(0.82)], startPoint: .center, endPoint: .bottom))
                        VStack(alignment: .leading, spacing: 8) {
                            Text("CURATED FOR YOUR NEXT CHAPTER").font(.system(size: 8, weight: .semibold)).tracking(1.5).foregroundStyle(FolioPalette.gold)
                            Text("Epic Reads\nFor Every Mood").font(.system(size: 27, design: .serif)).foregroundStyle(FolioPalette.cream)
                            Text("Find a story worth staying up for.").font(.system(size: 11, design: .serif)).foregroundStyle(FolioPalette.cream.opacity(0.75))
                        }.padding(17)
                    }.clipShape(RoundedRectangle(cornerRadius: 16)).overlay(RoundedRectangle(cornerRadius: 16).stroke(FolioPalette.gold.opacity(0.22), lineWidth: 0.8))
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Popular Categories").font(.system(size: 22, design: .serif)).foregroundStyle(FolioPalette.cream)
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 9) {
                            genreTile("Fantasy", symbol: "sparkles", color: Color(red: 0.22, green: 0.34, blue: 0.47))
                            genreTile("Mystery", symbol: "eye", color: Color(red: 0.36, green: 0.25, blue: 0.22))
                            genreTile("Sci-Fi", symbol: "moon.stars", color: Color(red: 0.20, green: 0.30, blue: 0.37))
                            genreTile("Romance", symbol: "heart", color: Color(red: 0.43, green: 0.24, blue: 0.25))
                            genreTile("Classics", symbol: "book.closed", color: Color(red: 0.37, green: 0.30, blue: 0.22))
                            genreTile("Adventure", symbol: "mountain.2", color: Color(red: 0.25, green: 0.35, blue: 0.27))
                        }
                    }
                    HStack(alignment: .firstTextBaseline) {
                        Text(selectedGenre == "Fantasy" ? "Popular in Fantasy" : "Explore \(selectedGenre)")
                            .font(.system(size: 22, design: .serif)).foregroundStyle(FolioPalette.cream)
                        Spacer()
                        if loading { ProgressView().tint(FolioPalette.gold).scaleEffect(0.8) }
                    }
                    if let errorText {
                        Text(errorText).font(.system(size: 12, design: .serif)).foregroundStyle(FolioPalette.muted)
                    }
                    if results.isEmpty && !loading {
                        Text("Choose a category to discover books from the catalogue.")
                            .font(.system(size: 12, design: .serif)).foregroundStyle(FolioPalette.muted).padding(.vertical, 14)
                    } else {
                        ForEach(results.prefix(8)) { item in
                            HStack(spacing: 12) {
                                AsyncImage(url: URL(string: item.coverURL ?? "")) { image in image.resizable().scaledToFill() } placeholder: {
                                    RoundedRectangle(cornerRadius: 5).fill(FolioPalette.cardElevated).overlay(Image(systemName: "book.closed").foregroundStyle(FolioPalette.gold))
                                }.frame(width: 58, height: 82).clipShape(RoundedRectangle(cornerRadius: 5))
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(item.title).font(.system(size: 15, design: .serif)).foregroundStyle(FolioPalette.cream).lineLimit(2)
                                    Text(item.author).font(.system(size: 11)).foregroundStyle(FolioPalette.muted).lineLimit(1)
                                    Text(item.sourceLabel).font(.system(size: 9)).foregroundStyle(FolioPalette.gold)
                                }
                                Spacer()
                                Image(systemName: "arrow.up.right").font(.system(size: 11)).foregroundStyle(FolioPalette.gold)
                            }.padding(10).background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 13, style: .continuous)).folioGlassSurface(cornerRadius: 13)
                        }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
                .padding(.bottom, 28)
                .frame(maxWidth: 520)
                .frame(maxWidth: .infinity)
            }
        }
        .task { await load("Fantasy") }
        .sheet(isPresented: $showReadingRoom) { FolioCommunityView() }
    }

    private func genreTile(_ title: String, symbol: String, color: Color) -> some View {
        Button {
            selectedGenre = title
            Task { await load(title) }
        } label: {
            ZStack(alignment: .bottomLeading) {
                RoundedRectangle(cornerRadius: 12).fill(LinearGradient(colors: [color, color.opacity(0.38)], startPoint: .topLeading, endPoint: .bottomTrailing))
                Image(systemName: symbol).font(.system(size: 28, weight: .ultraLight)).foregroundStyle(.white.opacity(0.38)).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing).padding(10)
                Text(title).font(.system(size: 12, design: .serif)).foregroundStyle(.white).padding(10)
            }.frame(height: 88).folioGlassSurface(cornerRadius: 12).overlay(RoundedRectangle(cornerRadius: 12).stroke(.white.opacity(0.09), lineWidth: 0.8))
        }.buttonStyle(.plain)
    }

    @MainActor private func load(_ genre: String) async {
        loading = true
        errorText = nil
        defer { loading = false }
        do {
            let term = genre == "Sci-Fi" ? "science fiction" : genre == "Classics" ? "classic literature" : genre.lowercased()
            results = try await BookLookupService().searchCatalogue(query: term)
        } catch {
            results = []
            errorText = "The catalogue is taking a moment. Please try again."
        }
    }
}

import SwiftUI

struct CommunityPost: Identifiable {
    let id: String
    let name: String
    let handle: String
    let title: String
    let book: String
    let body: String
    let likes: Int
    let mark: String
}

struct FolioCommunityView: View {
    @EnvironmentObject private var auth: AuthManager
    @AppStorage("folio.readerName") private var readerName = ""
    @State private var liked: Set<String> = []
    @State private var draft = ""
    @State private var isReview = false
    @State private var reviewBook = ""
    @State private var rating = 5
    @State private var showingComposer = false
    @State private var selectedForComments: CommunityPost?
    @State private var isPublishing = false
    @State private var notice: String?
    @State private var posts: [CommunityPost] = []

    var body: some View {
        NavigationStack {
            ZStack {
                FolioAtmosphere(strength: 0.16)
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 25) {
                        HStack {
                            VStack(alignment: .leading, spacing: 5) {
                                Text("FOLIO · COMMUNITY").font(.system(size: 9, weight: .semibold)).tracking(2).foregroundStyle(FolioPalette.gold)
                                Text("The Reading Room").font(.system(size: 30, design: .serif))
                            }
                            Spacer()
                            Image(systemName: "text.book.closed").font(.system(size: 21, weight: .ultraLight))
                        }
                        .foregroundStyle(FolioPalette.cream)
                        VStack(alignment: .leading, spacing: 6) {
                            Text("A PLACE FOR BOOKISH CONVERSATION").font(.system(size: 8, weight: .semibold)).tracking(1.5).foregroundStyle(FolioPalette.gold)
                            Text("Stories are better\nwhen shared.").font(.system(size: 29, design: .serif))
                        }
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("A thoughtful corner for readers.").font(.system(size: 13, design: .serif).italic()).foregroundStyle(FolioPalette.muted)
                                if let notice { Text(notice).font(.system(size: 10)).foregroundStyle(FolioPalette.muted) }
                            }
                            Spacer()
                            Button { showingComposer = true } label: {
                                Image(systemName: "square.and.pencil").padding(12)
                                    .background(FolioPalette.gold)
                                    .foregroundStyle(Color.black).clipShape(Circle())
                            }
                        }
                        if posts.isEmpty {
                            VStack(spacing: 10) {
                                Image(systemName: "text.book.closed").font(.system(size: 27, weight: .light))
                                Text("A quiet room, for now.").font(.system(size: 20, design: .serif))
                                Text(auth.user == nil ? "Sign in to share the first real reading note." : "No one has posted yet. You could be the first.").foregroundStyle(FolioPalette.muted)
                                    .font(.system(size: 12, design: .serif)).foregroundStyle(.secondary).multilineTextAlignment(.center)
                                if auth.user != nil {
                                    Button("Write the first note") { showingComposer = true }
                                        .font(.system(size: 12, weight: .medium)).padding(.top, 4)
                                }
                            }
                            .frame(maxWidth: .infinity).padding(.vertical, 48)
                             .background(FolioPalette.card, in: RoundedRectangle(cornerRadius: 18))
                            .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(FolioPalette.border, lineWidth: 1))
                            .foregroundStyle(FolioPalette.cream)
                        } else {
                            ForEach(posts) { post in postCard(post) }
                        }
                    }
                    .foregroundStyle(FolioPalette.cream)
                    .padding(22)
                }
            }
             .navigationBarHidden(true)
            .preferredColorScheme(.dark)
            .task { await refreshFeed() }
            .sheet(isPresented: $showingComposer) {
                NavigationStack {
                    Form {
                        Section("WHAT WOULD YOU LIKE TO SHARE?") {
                            Picker("Post type", selection: $isReview) {
                                Text("Reading note").tag(false)
                                Text("Book review").tag(true)
                            }
                            .pickerStyle(.segmented)
                            if isReview {
                                TextField("Book title and author", text: $reviewBook)
                                Picker("Your rating", selection: $rating) {
                                    ForEach(1...5, id: \.self) { value in
                                        Text(String(repeating: "★", count: value)).tag(value)
                                    }
                                }
                                .pickerStyle(.segmented)
                            }
                            TextEditor(text: $draft).frame(minHeight: 140)
                                .overlay(alignment: .topLeading) {
                                    if draft.isEmpty {
                                        Text(isReview ? "What did this book make you feel?" : "What's on your reading mind?")
                                            .font(.system(size: 13, design: .serif)).foregroundStyle(.tertiary)
                                            .padding(.top, 8).padding(.leading, 5).allowsHitTesting(false)
                                    }
                                }
                        }
                        Section {
                            Button {
                                Task { await publishPost() }
                            } label: {
                                HStack {
                                    if isPublishing { ProgressView() }
                                    Text("Share with the reading room")
                                }
                                .frame(maxWidth: .infinity)
                            }
                            .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isPublishing || auth.user == nil)
                            if auth.user == nil {
                                Text("Connect Google in your profile to publish and join discussions.")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                     .navigationTitle("Write a note")
                    .preferredColorScheme(.dark)
                    .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Close") { showingComposer = false } } }
                }
            }
            .sheet(item: $selectedForComments) { post in
                CommentSheet(post: post).environmentObject(auth)
                    .presentationDetents([.medium, .large])
            }
        }
    }

    private func postCard(_ post: CommunityPost) -> some View {
        VStack(alignment: .leading, spacing: 13) {
            HStack(spacing: 10) {
                Text(post.mark).font(.system(size: 15, design: .serif))
                    .frame(width: 34, height: 34) .background(FolioPalette.goldSoft).foregroundStyle(FolioPalette.gold).clipShape(Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text(post.name).font(.system(size: 12, weight: .semibold))
                    Text(post.handle).font(.system(size: 10)).foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "ellipsis").foregroundStyle(.secondary)
            }
            Text(post.title).font(.system(size: 20, design: .serif))
            Text(post.book.uppercased()).font(.system(size: 9, weight: .medium)).tracking(1.2).foregroundStyle(.secondary)
            Text(post.body).font(.system(size: 14, design: .serif)).lineSpacing(4)
            Divider().overlay(FolioPalette.border)
            HStack {
                Button {
                    guard auth.user != nil else {
                        notice = "Sign in from your profile to like a reading note."
                        return
                    }
                    let wasLiked = liked.contains(post.id)
                    if wasLiked { liked.remove(post.id) } else { liked.insert(post.id) }
                    SoundEffects.softTap()
                    Task {
                        do { try await CommunityService().setLiked(!wasLiked, postID: post.id) }
                        catch {
                            if wasLiked { liked.insert(post.id) } else { liked.remove(post.id) }
                            notice = error.localizedDescription
                        }
                    }
                } label: {
                    Label("\(post.likes + (liked.contains(post.id) ? 1 : 0))", systemImage: liked.contains(post.id) ? "heart.fill" : "heart")
                }
                .tint(liked.contains(post.id) ? .red : .secondary)
                Spacer()
                Button { selectedForComments = post } label: {
                    Label("Discuss", systemImage: "bubble.right")
                }
                .foregroundStyle(.secondary)
            }
            .font(.system(size: 11, weight: .medium))
        }
         .padding(18).background(FolioPalette.card, in: RoundedRectangle(cornerRadius: 18)).overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(FolioPalette.border, lineWidth: 1))
    }

    @MainActor
    private func refreshFeed() async {
        do {
            posts = try await CommunityService().fetchPosts()
        } catch {
            notice = "The community feed is temporarily unavailable."
        }
    }

    @MainActor
    private func publishPost() async {
        guard let user = auth.user else { return }
        isPublishing = true
        defer { isPublishing = false }
        let clean = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        let displayName = readerName.isEmpty ? (user.displayName ?? "A Folio reader") : readerName
        let handle = "@" + String(displayName.lowercased().filter { $0.isLetter || $0.isNumber }.prefix(18))
        let post = CommunityPost(id: UUID().uuidString, name: displayName, handle: handle, title: isReview ? "A reader’s review · \(rating)/5" : "A note from my reading journal", book: isReview ? reviewBook : "Currently reading", body: clean, likes: 0, mark: String(displayName.prefix(1)))
        do {
            try await CommunityService().publish(post, userID: user.uid)
            draft = ""
            reviewBook = ""
            isReview = false
            showingComposer = false
            notice = "Your note has been shared."
            await refreshFeed()
        } catch {
            notice = "Couldn't publish just now. Please try again."
        }
    }
}

private struct CommentSheet: View {
    @EnvironmentObject private var auth: AuthManager
    let post: CommunityPost
    @State private var comment = ""
    @State private var comments: [String] = []
    @State private var message: String?

    var body: some View {
        NavigationStack {
            List {
                Section(post.title) {
                    Text(post.body).font(.system(size: 14, design: .serif))
                }
                Section("COMMENTS") {
                    if comments.isEmpty { Text("Be the first to add a thoughtful note.").foregroundStyle(.secondary) }
                    ForEach(Array(comments.enumerated()), id: \.offset) { item in
                        Text(item.element).font(.system(size: 13, design: .serif))
                    }
                }
                Section {
                    TextField("Write a comment…", text: $comment, axis: .vertical)
                    Button("Post comment") { Task { await sendComment() } }
                        .disabled(auth.user == nil || comment.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    if let message { Text(message).font(.caption).foregroundStyle(.secondary) }
                    if auth.user == nil { Text("Sign in to join the conversation.").font(.caption).foregroundStyle(.secondary) }
                }
            }
            .navigationTitle("Conversation")
             .navigationBarTitleDisplayMode(.inline)
            .preferredColorScheme(.dark)
            .task { await loadComments() }
        }
    }

    @MainActor
    private func loadComments() async {
        comments = (try? await CommunityService().fetchComments(postID: post.id)) ?? []
    }

    @MainActor
    private func sendComment() async {
        guard let user = auth.user else { return }
        do {
            try await CommunityService().addComment(comment, postID: post.id, userID: user.uid, displayName: user.displayName ?? "Reader")
            comment = ""
            await loadComments()
        } catch {
            message = "Couldn't send your comment. Try again."
        }
    }
}
