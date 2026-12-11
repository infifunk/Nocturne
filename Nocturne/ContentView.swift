import SwiftUI
import UniformTypeIdentifiers
import PDFKit
import QuickLook

struct RootView: View {
    @EnvironmentObject private var catalog: CatalogViewModel
    @State private var selectedTab = AppTab.library
    @AppStorage("nocturne.hasSeenWelcome") private var hasSeenWelcome = false
    @AppStorage("nocturne.theme") private var appTheme = "automatic"
    @AppStorage("nocturne.appearance") private var appAppearance = "dark"
    var body: some View {
        ZStack {
            TabView(selection: $selectedTab) {
                LibraryView().tabItem { Label("Library", systemImage: "books.vertical") }.tag(AppTab.library)
                DiscoverView().tabItem { Label("Discover", systemImage: "sparkle.magnifyingglass") }.tag(AppTab.discover)
                ImportView().tabItem { Label("Import", systemImage: "square.and.arrow.down") }.tag(AppTab.importBook)
                SearchView().tabItem { Label("Search", systemImage: "magnifyingglass") }.tag(AppTab.search)
                SettingsView().tabItem { Label("Settings", systemImage: "slider.horizontal.3") }.tag(AppTab.settings)
            }
            .tint(NocturnePalette.brass)
            .id(appTheme + appAppearance)
            if !hasSeenWelcome {
                WelcomeScreen {
                    withAnimation(.easeInOut(duration: 0.45)) { hasSeenWelcome = true }
                }
                .transition(.opacity)
                .zIndex(2)
            }
        }
        .task { await catalog.loadRegistryAndDiscover() }
    }
}
enum AppTab: Hashable { case library, discover, importBook, search, settings }

struct WelcomeScreen: View {
    let onContinue: () -> Void
    @State private var appeared = false

    var body: some View {
        ZStack {
            NocturnePalette.background.ignoresSafeArea()
            VStack(spacing: 22) {
                Spacer()
                ZStack {
                    Circle().stroke(NocturnePalette.brass.opacity(0.28), lineWidth: 1).frame(width: 156, height: 156)
                    Circle().stroke(NocturnePalette.brass.opacity(0.12), lineWidth: 1).frame(width: 184, height: 184)
                    Image(systemName: "book.closed.fill")
                        .font(.system(size: 58, weight: .light))
                        .foregroundStyle(NocturnePalette.brass)
                        .scaleEffect(appeared ? 1 : 0.72)
                }
                VStack(spacing: 9) {
                    Text("WELCOME TO").font(.system(size: 10, weight: .semibold)).tracking(3.5).foregroundStyle(NocturnePalette.brass)
                    Text("Nocturne").font(.system(size: 46, weight: .regular, design: .serif)).foregroundStyle(NocturnePalette.parchment)
                    Text("A quieter place for the stories you love.")
                        .font(.system(size: 13, design: .serif)).italic().foregroundStyle(NocturnePalette.muted)
                        .multilineTextAlignment(.center)
                }.opacity(appeared ? 1 : 0).offset(y: appeared ? 0 : 12)
                Spacer()
                Button(action: onContinue) {
                    Text("Enter the Library").font(.system(size: 14, weight: .semibold))
                        .frame(maxWidth: .infinity).padding(16)
                        .background(NocturnePalette.brass, in: Capsule())
                        .foregroundStyle(NocturnePalette.background)
                }
                .padding(.horizontal, 32).padding(.bottom, 28)
            }
            .padding(.top, 40)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.9).delay(0.15)) { appeared = true }
        }
    }
}

struct ScreenHeader: View {
    let eyebrow: String
    let title: String
    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(eyebrow.uppercased()).font(.system(size: 10, weight: .semibold, design: .rounded)).tracking(2.4).foregroundStyle(NocturnePalette.brass)
            Text(title).font(.system(size: 34, weight: .regular, design: .serif)).foregroundStyle(NocturnePalette.parchment)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct LibraryView: View {
    @EnvironmentObject private var library: LibraryStore
    @State private var selectedBook: LocalBook?
    @State private var showPrivate = false
    @State private var libraryQuery = ""
    var visibleBooks: [LocalBook] {
        let allowed = library.books.filter { showPrivate || !$0.isPrivate }
        let term = libraryQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !term.isEmpty else { return allowed }
        return allowed.filter { $0.title.localizedCaseInsensitiveContains(term) || $0.fileExtension.localizedCaseInsensitiveContains(term) }
    }
    var continueBooks: [LocalBook] { visibleBooks.filter { $0.lastOpened != nil }.sorted { ($0.lastOpened ?? .distantPast) > ($1.lastOpened ?? .distantPast) }.prefix(8).map { $0 } }
    var favoriteBooks: [LocalBook] { visibleBooks.filter { $0.isFavorite == true } }
    var recentlyAddedBooks: [LocalBook] { visibleBooks.sorted { $0.dateAdded > $1.dateAdded }.prefix(6).map { $0 } }
    var progressBooks: [LocalBook] { visibleBooks.filter { $0.progress > 0 }.sorted { $0.progress > $1.progress } }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    ScreenHeader(eyebrow: "A quieter kind of escape", title: "Your Library")
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("YOUR PERSONAL COLLECTION").font(.system(size: 10, weight: .semibold)).tracking(1.6).foregroundStyle(NocturnePalette.brass)
                            Text("\(visibleBooks.count) books on your shelves").font(.system(size: 19, design: .serif)).foregroundStyle(NocturnePalette.parchment)
                        }
                        Spacer()
                        Image(systemName: "books.vertical.fill").font(.system(size: 26)).foregroundStyle(NocturnePalette.brass)
                    }.padding(18).background(NocturnePalette.panel, in: RoundedRectangle(cornerRadius: 16))
                    Toggle("Show private books", isOn: $showPrivate).tint(NocturnePalette.brass).font(.caption).foregroundStyle(NocturnePalette.muted)
                    HStack(spacing: 10) {
                        Image(systemName: "magnifyingglass").foregroundStyle(NocturnePalette.muted)
                        TextField("Search your library", text: $libraryQuery).textInputAutocapitalization(.never).autocorrectionDisabled().foregroundStyle(NocturnePalette.parchment)
                        if !libraryQuery.isEmpty { Button { libraryQuery = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(NocturnePalette.muted) } }
                    }.padding(12).background(NocturnePalette.panel, in: RoundedRectangle(cornerRadius: 11))
                    if !favoriteBooks.isEmpty && libraryQuery.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("FAVORITES").font(.system(size: 10, weight: .semibold)).tracking(1.7).foregroundStyle(NocturnePalette.brass)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(alignment: .bottom, spacing: 12) {
                                    ForEach(favoriteBooks) { book in
                                        Button { selectedBook = book } label: {
                                            VStack(alignment: .leading, spacing: 6) {
                                                RoundedRectangle(cornerRadius: 5)
                                                    .fill(NocturnePalette.raised)
                                                    .overlay(Image(systemName: "book.closed.fill").font(.system(size: 23)).foregroundStyle(NocturnePalette.brass))
                                                    .frame(width: 86, height: 116)
                                                    .overlay(alignment: .topTrailing) { Image(systemName: "star.fill").font(.system(size: 9)).foregroundStyle(NocturnePalette.brass).padding(7) }
                                                Text(book.title).font(.system(size: 11, design: .serif)).foregroundStyle(NocturnePalette.parchment).lineLimit(2).frame(width: 86, alignment: .leading)
                                            }
                                        }.buttonStyle(.plain)
                                    }
                                }
                            }
                        }.padding(15).background(NocturnePalette.panel, in: RoundedRectangle(cornerRadius: 14))
                    }
                    if !continueBooks.isEmpty && libraryQuery.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("CONTINUE READING").font(.system(size: 10, weight: .semibold)).tracking(1.7).foregroundStyle(NocturnePalette.brass)
                            ForEach(continueBooks) { book in
                                Button { selectedBook = book } label: {
                                    HStack(spacing: 12) {
                                        Image(systemName: book.fileExtension == "pdf" ? "doc.richtext" : "book.closed.fill").font(.system(size: 19)).foregroundStyle(NocturnePalette.brass).frame(width: 42, height: 52).background(NocturnePalette.raised, in: RoundedRectangle(cornerRadius: 7))
                                        VStack(alignment: .leading, spacing: 5) {
                                            Text(book.title).font(.system(size: 15, design: .serif)).foregroundStyle(NocturnePalette.parchment).lineLimit(1)
                                            Text("Opened " + (book.lastOpened?.formatted(date: .abbreviated, time: .omitted) ?? "recently")).font(.system(size: 10)).foregroundStyle(NocturnePalette.muted)
                                            ProgressView(value: book.progress).tint(NocturnePalette.brass)
                                        }
                                        Spacer()
                                        Image(systemName: "chevron.right").font(.system(size: 11, weight: .semibold)).foregroundStyle(NocturnePalette.muted)
                                    }
                                }.buttonStyle(.plain)
                            }
                        }.padding(16).background(NocturnePalette.panel, in: RoundedRectangle(cornerRadius: 14))
                    }
                    if !recentlyAddedBooks.isEmpty && libraryQuery.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("RECENTLY ADDED").font(.system(size: 10, weight: .semibold)).tracking(1.7).foregroundStyle(NocturnePalette.brass)
                            ForEach(recentlyAddedBooks) { book in
                                Button { selectedBook = book } label: {
                                    HStack(spacing: 10) {
                                        Image(systemName: "book.closed").foregroundStyle(NocturnePalette.brass).frame(width: 34, height: 42).background(NocturnePalette.raised, in: RoundedRectangle(cornerRadius: 6))
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(book.title).font(.system(size: 13, design: .serif)).foregroundStyle(NocturnePalette.parchment).lineLimit(1)
                                            Text("\(book.displayFormat) · Added \(book.dateAdded.formatted(date: .abbreviated, time: .omitted))").font(.system(size: 10)).foregroundStyle(NocturnePalette.muted)
                                        }
                                        Spacer()
                                        Image(systemName: "chevron.right").font(.system(size: 10)).foregroundStyle(NocturnePalette.muted)
                                    }
                                }.buttonStyle(.plain)
                            }
                        }.padding(15).background(NocturnePalette.panel, in: RoundedRectangle(cornerRadius: 14))
                    }
                    if !progressBooks.isEmpty && libraryQuery.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("READING PROGRESS").font(.system(size: 10, weight: .semibold)).tracking(1.7).foregroundStyle(NocturnePalette.brass)
                            ForEach(progressBooks) { book in
                                VStack(alignment: .leading, spacing: 5) {
                                    HStack { Text(book.title).font(.system(size: 12, design: .serif)).foregroundStyle(NocturnePalette.parchment).lineLimit(1); Spacer(); Text("\(Int(book.progress * 100))%").font(.system(size: 10, weight: .semibold)).foregroundStyle(NocturnePalette.brass) }
                                    ProgressView(value: book.progress).tint(NocturnePalette.brass)
                                }
                            }
                        }.padding(15).background(NocturnePalette.panel, in: RoundedRectangle(cornerRadius: 14))
                    }
                    if visibleBooks.isEmpty {
                        VStack(spacing: 12) {
                            Image(systemName: "books.vertical").font(.system(size: 42)).foregroundStyle(NocturnePalette.brass)
                            Text("Your shelves are waiting").font(.system(size: 21, design: .serif)).foregroundStyle(NocturnePalette.parchment)
                            Text(libraryQuery.isEmpty ? "Import an EPUB, PDF, text book, or comic archive to begin your collection." : "No books match “\(libraryQuery)”.").font(.system(size: 13)).foregroundStyle(NocturnePalette.muted).multilineTextAlignment(.center)
                        }.frame(maxWidth: .infinity).padding(28).background(NocturnePalette.panel, in: RoundedRectangle(cornerRadius: 16))
                    } else {
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 18) {
                            ForEach(visibleBooks) { book in
                                Button { selectedBook = book } label: {
                                    VStack(alignment: .leading, spacing: 7) {
                                        ZStack {
                                            RoundedRectangle(cornerRadius: 8).fill(NocturnePalette.raised)
                                            VStack(spacing: 10) {
                                                Image(systemName: book.fileExtension == "pdf" ? "doc.richtext" : (["cbz","cbr","zip"].contains(book.fileExtension) ? "rectangle.stack" : "book.closed.fill"))
                                                    .font(.system(size: 35)).foregroundStyle(NocturnePalette.brass)
                                                Text(book.displayFormat).font(.system(size: 10, weight: .bold)).tracking(1.5).foregroundStyle(NocturnePalette.parchment)
                                            }
                                        }.frame(height: 150)
                                        Text(book.title).font(.system(size: 15, design: .serif)).foregroundStyle(NocturnePalette.parchment).lineLimit(2).frame(maxWidth: .infinity, alignment: .leading)
                                        if book.isPrivate { Label("Private", systemImage: "lock.fill").font(.system(size: 9)).foregroundStyle(NocturnePalette.brass) }
                                        if book.progress > 0 { ProgressView(value: book.progress).tint(NocturnePalette.brass) }
                                    }
                                }.buttonStyle(.plain).contextMenu {
                                    Button { library.toggleFavorite(book) } label: { Label(book.isFavorite == true ? "Remove from Favorites" : "Add to Favorites", systemImage: "star") }
                                    Button { library.togglePrivate(book) } label: { Label(book.isPrivate ? "Make public" : "Mark private", systemImage: "lock") }
                                    Button(role: .destructive) { library.remove(book) } label: { Label("Remove from library", systemImage: "trash") }
                                }
                            }
                        }
                    }
                    Text("BOOKS STAY ON THIS DEVICE").font(.system(size: 9, weight: .semibold)).tracking(1.8).foregroundStyle(NocturnePalette.muted).frame(maxWidth: .infinity).padding(.top, 8)
                }.padding(20)
            }.background(NocturnePalette.background.ignoresSafeArea()).toolbar(.hidden, for: .navigationBar)
        }
        .sheet(item: $selectedBook) { book in
            if book.fileExtension == "epub" {
                EPUBReaderScreen(book: book)
            } else if ["cbz", "cbr"].contains(book.fileExtension) {
                CBZReaderScreen(book: book)
            } else {
                ReaderScreen(book: book)
            }
        }
    }
}

struct DiscoverView: View {
    @EnvironmentObject private var catalog: CatalogViewModel
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    ScreenHeader(eyebrow: "Explore the shelves", title: "Discover")
                    Text("BOOKS & COMICS FROM YOUR CATALOGS").font(.system(size: 10, weight: .semibold)).tracking(1.7).foregroundStyle(NocturnePalette.brass)
                    if catalog.isLoading && catalog.discoverBooks.isEmpty { ProgressView("Gathering the catalogs…").tint(NocturnePalette.brass).padding(.vertical, 30) }
                    if let error = catalog.errorMessage { Text(error).font(.caption).foregroundStyle(NocturnePalette.muted).padding(12).background(NocturnePalette.panel, in: RoundedRectangle(cornerRadius: 10)) }
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 18) { ForEach(catalog.discoverBooks) { BookTile(book: $0) } }
                    if catalog.discoverBooks.isEmpty && !catalog.isLoading { Button("Try again") { Task { await catalog.loadRegistryAndDiscover() } }.tint(NocturnePalette.brass) }
                }.padding(20)
            }.background(NocturnePalette.background.ignoresSafeArea()).toolbar(.hidden, for: .navigationBar)
        }
    }
}
struct BookTile: View {
    @EnvironmentObject private var library: LibraryStore
    let book: Book
    @State private var isDownloading = false
    @State private var downloadMessage: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            ZStack {
                RoundedRectangle(cornerRadius: 8).fill(NocturnePalette.raised)
                if let url = book.coverURL {
                    AsyncImage(url: url) { image in image.resizable().scaledToFill() } placeholder: { Image(systemName: "book.closed").foregroundStyle(NocturnePalette.brass) }.clipShape(RoundedRectangle(cornerRadius: 8))
                } else { Image(systemName: "book.closed").font(.system(size: 35)).foregroundStyle(NocturnePalette.brass) }
            }.frame(height: 178).clipped()
            Text(book.title).font(.system(size: 14, weight: .medium, design: .serif)).foregroundStyle(NocturnePalette.parchment).lineLimit(2)
            Text(book.authorLine).font(.system(size: 11)).foregroundStyle(NocturnePalette.muted).lineLimit(1)
            Text(book.sourceName.uppercased()).font(.system(size: 8, weight: .semibold)).tracking(1).foregroundStyle(NocturnePalette.brass)
            if let downloadURL = book.downloadURL {
                Button {
                    Task {
                        isDownloading = true
                        downloadMessage = nil
                        defer { isDownloading = false }
                        do {
                            try await library.downloadAndImport(downloadURL, title: book.title, preferredExtension: book.downloadFormat)
                            downloadMessage = "Saved offline"
                        } catch { downloadMessage = error.localizedDescription }
                    }
                } label: {
                    HStack(spacing: 6) {
                        if isDownloading { ProgressView().tint(NocturnePalette.background) }
                        else { Image(systemName: "arrow.down.circle") }
                        Text(isDownloading ? "Downloading…" : "Download")
                    }
                    .font(.system(size: 11, weight: .semibold))
                    .frame(maxWidth: .infinity).padding(.vertical, 9)
                    .background(NocturnePalette.brass, in: Capsule())
                    .foregroundStyle(NocturnePalette.background)
                }
                .disabled(isDownloading)
            } else {
                Text("No download link").font(.system(size: 10)).foregroundStyle(NocturnePalette.muted)
            }
            if let downloadMessage {
                Text(downloadMessage).font(.system(size: 10)).foregroundStyle(downloadMessage == "Saved offline" ? NocturnePalette.brass : .red).lineLimit(2)
            }
        }
    }
}

struct SearchView: View {
    @EnvironmentObject private var catalog: CatalogViewModel
    @EnvironmentObject private var library: LibraryStore
    @State private var query = ""
    @State private var downloadingIDs: Set<String> = []
    @State private var downloadMessages: [String: String] = [:]
    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 18) {
                ScreenHeader(eyebrow: "Find your next story", title: "Search")
                HStack {
                    Image(systemName: "magnifyingglass").foregroundStyle(NocturnePalette.muted)
                    TextField("Title, author, or keyword", text: $query).textInputAutocapitalization(.never).submitLabel(.search).onSubmit { Task { await catalog.search(query) } }
                    if !query.isEmpty { Button { query = ""; catalog.searchResults = [] } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(NocturnePalette.muted) } }
                }.padding(13).background(NocturnePalette.panel, in: RoundedRectangle(cornerRadius: 12))
                if catalog.isLoading { ProgressView().tint(NocturnePalette.brass) }
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 14) {
                        ForEach(catalog.searchResults) { book in
                            HStack(spacing: 12) {
                                Image(systemName: "book.closed").frame(width: 54, height: 74).background(NocturnePalette.raised, in: RoundedRectangle(cornerRadius: 5)).foregroundStyle(NocturnePalette.brass)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(book.title).font(.system(size: 15, design: .serif)).foregroundStyle(NocturnePalette.parchment)
                                    Text(book.authorLine).font(.caption).foregroundStyle(NocturnePalette.muted)
                                    Text(book.sourceName).font(.system(size: 10)).foregroundStyle(NocturnePalette.brass)
                                    if let message = downloadMessages[book.id] {
                                        Text(message).font(.system(size: 9)).foregroundStyle(message == "Saved offline" ? NocturnePalette.brass : .red).lineLimit(1)
                                    }
                                }
                                Spacer()
                                if let url = book.downloadURL {
                                    Button {
                                        Task {
                                            downloadingIDs.insert(book.id)
                                            defer { downloadingIDs.remove(book.id) }
                                            do {
                                                try await library.downloadAndImport(url, title: book.title, preferredExtension: book.downloadFormat)
                                                downloadMessages[book.id] = "Saved offline"
                                            } catch { downloadMessages[book.id] = error.localizedDescription }
                                        }
                                    } label: {
                                        if downloadingIDs.contains(book.id) { ProgressView().tint(NocturnePalette.brass) }
                                        else { Image(systemName: "arrow.down.circle.fill").font(.system(size: 21)).foregroundStyle(NocturnePalette.brass) }
                                    }.disabled(downloadingIDs.contains(book.id))
                                }
                            }
                        }
                    }
                }; Spacer()
            }.padding(20).background(NocturnePalette.background.ignoresSafeArea()).toolbar(.hidden, for: .navigationBar)
        }
    }
}

struct ImportView: View {
    @EnvironmentObject private var library: LibraryStore
    @State private var showingImporter = false
    @State private var status: String?
    @State private var failed = false
    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 22) {
                ScreenHeader(eyebrow: "Bring your own stories", title: "Import")
                VStack(spacing: 14) {
                    Image(systemName: "doc.badge.plus").font(.system(size: 42)).foregroundStyle(NocturnePalette.brass)
                    Text("Add a book to Nocturne").font(.system(size: 21, design: .serif)).foregroundStyle(NocturnePalette.parchment)
                    Text("Files are copied into Nocturne and remain available offline. Supported: EPUB, PDF, TXT, CBZ, CBR and ZIP.").font(.system(size: 13)).foregroundStyle(NocturnePalette.muted).multilineTextAlignment(.center)
                    Button { showingImporter = true } label: { Label("Choose a file", systemImage: "folder").font(.system(size: 14, weight: .semibold)).padding(.horizontal, 22).padding(.vertical, 13).background(NocturnePalette.brass, in: Capsule()).foregroundStyle(NocturnePalette.background) }
                }.frame(maxWidth: .infinity).padding(28).background(NocturnePalette.panel, in: RoundedRectangle(cornerRadius: 18))
                if let status { Text(status).font(.caption).foregroundStyle(failed ? .red : NocturnePalette.brass).padding(12).frame(maxWidth: .infinity, alignment: .leading).background(NocturnePalette.panel, in: RoundedRectangle(cornerRadius: 10)) }
                Spacer()
            }.padding(20).background(NocturnePalette.background.ignoresSafeArea()).toolbar(.hidden, for: .navigationBar)
        }
        .fileImporter(isPresented: $showingImporter, allowedContentTypes: [.epub, .pdf, .plainText, .zip, .data], allowsMultipleSelection: false) { result in
            switch result {
            case .success(let urls):
                guard let url = urls.first else { return }
                do { try library.importFile(url); status = "Added \(url.deletingPathExtension().lastPathComponent) to your library."; failed = false }
                catch { status = error.localizedDescription; failed = true }
            case .failure(let error): status = error.localizedDescription; failed = true
            }
        }
    }
}

struct ReaderScreen: View {
    @EnvironmentObject private var library: LibraryStore
    @Environment(\.dismiss) private var dismiss
    let book: LocalBook
    @State private var text = ""
    @AppStorage("nocturne.reader.fontSize") private var fontSize: Double = 19
    @AppStorage("nocturne.reader.typeface") private var readerTypeface = "serif"
    @AppStorage("nocturne.reader.theme") private var readerTheme = "dark"
    @AppStorage("nocturne.reader.textColor") private var readerTextColor = "default"
    @AppStorage("nocturne.reader.pageMode") private var readerPageMode = "scroll"
    @State private var currentTextPage = 0
    @State private var loadError: String?
    private var textPages: [String] {
        let characters = Array(text)
        guard !characters.isEmpty else { return [""] }
        return stride(from: 0, to: characters.count, by: 1800).map { start in
            String(characters[start..<min(start + 1800, characters.count)])
        }
    }
    private var pageBackground: Color {
        switch readerTheme {
        case "parchment": return Color(red: 0.91, green: 0.86, blue: 0.75)
        case "night": return Color(red: 0.025, green: 0.025, blue: 0.035)
        default: return NocturnePalette.background
        }
    }
    private var pageForeground: Color {
        switch readerTextColor {
        case "cream": return Color(red: 0.91, green: 0.86, blue: 0.75)
        case "white": return .white
        case "black": return Color(red: 0.08, green: 0.07, blue: 0.06)
        case "sepia": return Color(red: 0.43, green: 0.29, blue: 0.18)
        case "gold": return Color(red: 0.78, green: 0.65, blue: 0.39)
        default: return readerTheme == "parchment" ? Color(red: 0.20, green: 0.16, blue: 0.12) : Color(red: 0.88, green: 0.85, blue: 0.79)
        }
    }
    private var textDesign: Font.Design { readerTypeface == "rounded" ? .rounded : (readerTypeface == "standard" ? .default : .serif) }
    var body: some View {
        NavigationStack {
            Group {
                if book.fileExtension == "pdf" {
                    PDFReaderView(url: library.fileURL(for: book), pageMode: readerPageMode, pageColor: readerTheme, initialProgress: book.progress) { progress in
                        library.setProgress(progress, for: book)
                    }
                } else if book.fileExtension == "txt" {
                    if readerPageMode == "paged" {
                        TabView(selection: $currentTextPage) {
                            ForEach(textPages.indices, id: \.self) { index in
                                ScrollView {
                                    Text(textPages[index]).font(.system(size: fontSize, design: textDesign)).foregroundStyle(pageForeground).lineSpacing(8).frame(maxWidth: .infinity, alignment: .leading).padding(22)
                                }.background(pageBackground).tag(index)
                            }
                        }.tabViewStyle(.page(indexDisplayMode: .automatic)).background(pageBackground)
                    } else {
                        ScrollViewReader { proxy in
                            ScrollView {
                                LazyVStack(alignment: .leading, spacing: 0) {
                                    ForEach(textPages.indices, id: \.self) { index in
                                        Text(textPages[index])
                                            .font(.system(size: fontSize, design: textDesign))
                                            .foregroundStyle(pageForeground)
                                            .lineSpacing(8)
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                            .padding(22)
                                            .id(index)
                                            .onAppear {
                                                if textPages.count > 1 {
                                                    library.setProgress(Double(index) / Double(textPages.count - 1), for: book)
                                                }
                                            }
                                    }
                                }
                            }
                            .background(pageBackground)
                            .onChange(of: textPages.count) { _, count in
                                guard count > 0 else { return }
                                proxy.scrollTo(currentTextPage, anchor: .top)
                            }
                        }
                    }
                } else if ["epub","cbz","cbr","zip"].contains(book.fileExtension) {
                    QuickLookReader(url: library.fileURL(for: book))
                } else {
                    ContentUnavailableView("Can't open this format", systemImage: "doc.questionmark")
                }
            }
            .background(NocturnePalette.background)
            .navigationTitle(book.title).navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("Close") { dismiss() }.tint(NocturnePalette.brass) }
                if book.fileExtension == "txt" {
                    ToolbarItem(placement: .topBarTrailing) { Menu {
                        Section("Text size") { Slider(value: $fontSize, in: 14...30, step: 1); Text("\(Int(fontSize)) pt") }
                        Section("Typeface") { Picker("Typeface", selection: $readerTypeface) { Text("Serif").tag("serif"); Text("Standard").tag("standard"); Text("Rounded").tag("rounded") } }
                        Section("Background color") { Picker("Background color", selection: $readerTheme) { Text("Warm dark").tag("dark"); Text("Parchment").tag("parchment"); Text("Midnight").tag("night") } }
                        Section("Text color") { Picker("Text color", selection: $readerTextColor) { Text("Default").tag("default"); Text("Cream").tag("cream"); Text("White").tag("white"); Text("Black").tag("black"); Text("Sepia").tag("sepia"); Text("Gold").tag("gold") } }
                        Section("Page navigation") { Picker("Page navigation", selection: $readerPageMode) { Text("Continuous scroll").tag("scroll"); Text("Page by page").tag("paged") }.pickerStyle(.inline) }
                    } label: { Image(systemName: "textformat.size").foregroundStyle(NocturnePalette.brass) } }
                }
            }
            .toolbarBackground(NocturnePalette.background, for: .navigationBar)
        }
        .task {
            library.markOpened(book)
            if book.fileExtension == "txt" {
                do {
                    text = try String(contentsOf: library.fileURL(for: book), encoding: .utf8)
                    currentTextPage = min(Int(book.progress * Double(max(textPages.count - 1, 0))), max(textPages.count - 1, 0))
                } catch { loadError = error.localizedDescription }
            }
        }
        .onChange(of: currentTextPage) { _, value in
            if readerPageMode == "paged", textPages.count > 1 {
                library.setProgress(Double(value) / Double(textPages.count - 1), for: book)
            }
        }
    }
}

struct PDFReaderView: UIViewRepresentable {
    let url: URL
    let pageMode: String
    let pageColor: String
    let initialProgress: Double
    let onProgress: (Double) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onProgress: onProgress) }

    private var backgroundColor: UIColor {
        switch pageColor {
        case "parchment": return UIColor(red: 0.91, green: 0.86, blue: 0.75, alpha: 1)
        case "night": return UIColor(red: 0.025, green: 0.025, blue: 0.035, alpha: 1)
        default: return UIColor(red: 0.075, green: 0.067, blue: 0.061, alpha: 1)
        }
    }
    func makeUIView(context: Context) -> PDFView {
        let view = PDFView()
        view.autoScales = true
        view.document = PDFDocument(url: url)
        context.coordinator.attach(to: view)
        apply(to: view)
        if let document = view.document, document.pageCount > 1 {
            let index = min(Int(initialProgress * Double(document.pageCount - 1)), document.pageCount - 1)
            view.go(to: document.page(at: index) ?? document.page(at: 0)!)
        }
        return view
    }
    func updateUIView(_ uiView: PDFView, context: Context) { apply(to: uiView) }
    private func apply(to view: PDFView) {
        view.displayMode = pageMode == "paged" ? .singlePage : .singlePageContinuous
        view.displayDirection = pageMode == "paged" ? .horizontal : .vertical
        view.backgroundColor = backgroundColor
        view.pageShadowsEnabled = true
    }

    final class Coordinator: NSObject {
        let onProgress: (Double) -> Void
        private var observer: NSObjectProtocol?
        init(onProgress: @escaping (Double) -> Void) { self.onProgress = onProgress }
        func attach(to view: PDFView) {
            observer = NotificationCenter.default.addObserver(forName: .PDFViewPageChanged, object: view, queue: .main) { [weak view, weak self] _ in
                guard let view, let self, let document = view.document, document.pageCount > 1,
                      let page = view.currentPage else { return }
                let index = document.index(for: page)
                self.onProgress(Double(max(index, 0)) / Double(document.pageCount - 1))
            }
        }
        deinit { if let observer { NotificationCenter.default.removeObserver(observer) } }
    }
}

struct QuickLookReader: UIViewControllerRepresentable {
    let url: URL
    func makeUIViewController(context: Context) -> QLPreviewController {
        let controller = QLPreviewController()
        controller.dataSource = context.coordinator
        return controller
    }
    func updateUIViewController(_ controller: QLPreviewController, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator(url: url) }
    final class Coordinator: NSObject, QLPreviewControllerDataSource {
        let url: URL
        init(url: URL) { self.url = url }
        func numberOfPreviewItems(in controller: QLPreviewController) -> Int { 1 }
        func previewController(_ controller: QLPreviewController, previewItemAt index: Int) -> QLPreviewItem { url as NSURL }
    }
}

struct SettingsView: View {
    @EnvironmentObject private var library: LibraryStore
    @AppStorage("nocturne.theme") private var theme = "automatic"
    @AppStorage("nocturne.appearance") private var appearance = "dark"
    @AppStorage("nocturne.reader.fontSize") private var fontSize: Double = 19
    @AppStorage("nocturne.reader.typeface") private var typeface = "serif"
    @AppStorage("nocturne.reader.theme") private var readerTheme = "dark"
    @AppStorage("nocturne.reader.textColor") private var readerTextColor = "default"
    @AppStorage("nocturne.reader.pageMode") private var pageMode = "scroll"
    @AppStorage("nocturne.privateReadingDefault") private var privateReadingDefault = false
    @State private var confirmDelete = false
    @State private var confirmRestore: URL?
    @State private var backupMessage: String?
    @State private var backupError = false
    @State private var backupRefresh = false
    @State private var backupShareURL: URL?
    @State private var showBackupImporter = false

    private func sizeText(_ bytes: Int64) -> String {
        ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    ScreenHeader(eyebrow: "Make it yours", title: "Settings")

                    settingsSection("APPEARANCE", subtitle: "Set Nocturne's atmosphere") {
                        settingsPicker("Seasonal theme", selection: $theme, options: [
                            ("automatic", "Automatic seasonal"),
                            ("winter", "Winter"),
                            ("spring", "Spring"),
                            ("summer", "Summer"),
                            ("autumn", "Autumn"),
                            ("christmas", "Christmas Forge"),
                            ("classic", "Dark Academia")
                        ])
                        settingsPicker("App appearance", selection: $appearance, options: [
                            ("system", "Follow device"),
                            ("light", "Light"),
                            ("dark", "Dark")
                        ])
                        Text(theme == "automatic" ? "Seasonal theme follows the calendar: winter (Dec–Feb), spring (Mar–May), summer (Jun–Aug), autumn (Sep–Nov)." : "Manual theme selection is active and overrides the seasonal calendar.")
                            .font(.system(size: 11)).foregroundStyle(NocturnePalette.muted)
                    }

                    settingsSection("READER PREFERENCES", subtitle: "Your reading experience is saved on this device") {
                        VStack(alignment: .leading, spacing: 7) {
                            HStack { Text("Text size"); Spacer(); Text("\(Int(fontSize)) pt").foregroundStyle(NocturnePalette.brass) }
                            Slider(value: $fontSize, in: 14...32, step: 1).tint(NocturnePalette.brass)
                        }
                        settingsPicker("Typeface", selection: $typeface, options: [("serif","Serif"),("standard","Standard"),("rounded","Rounded")])
                        settingsPicker("Reader background", selection: $readerTheme, options: [("dark","Warm dark"),("parchment","Parchment"),("night","Midnight")])
                        settingsPicker("Reader text color", selection: $readerTextColor, options: [("default","Default"),("cream","Cream"),("white","White"),("black","Black"),("sepia","Sepia"),("gold","Gold")])
                        settingsPicker("Page navigation", selection: $pageMode, options: [("scroll","Continuous scroll"),("paged","Page by page")])
                        Text("Font size, typeface, text color, and background apply to TXT and EPUB. PDF keeps its document text styling but uses your selected viewer background and navigation mode. Comics use image-page navigation.")
                            .font(.system(size: 11)).foregroundStyle(NocturnePalette.muted)
                    }

                    settingsSection("PRIVACY", subtitle: "Keep selected reading out of your normal history") {
                        Toggle("Default new imports to private", isOn: $privateReadingDefault).tint(NocturnePalette.brass).foregroundStyle(NocturnePalette.parchment)
                        Text("Private books remain stored on this device. They are hidden from the Library unless you turn on Show private books, and opening them does not update Continue Reading history.")
                            .font(.system(size: 11)).foregroundStyle(NocturnePalette.muted)
                    }

                    settingsSection("STORAGE", subtitle: "Manage books saved for offline reading") {
                        HStack { Label("Books stored on device", systemImage: "internaldrive"); Spacer(); Text(sizeText(library.storageBytes)).foregroundStyle(NocturnePalette.brass) }
                            .font(.system(size: 13)).foregroundStyle(NocturnePalette.parchment)
                        HStack { Text("Installed books"); Spacer(); Text("\(library.books.count)").foregroundStyle(NocturnePalette.brass) }
                            .font(.system(size: 13)).foregroundStyle(NocturnePalette.parchment)
                        if library.books.isEmpty {
                            Text("No downloaded books yet.").font(.system(size: 12)).foregroundStyle(NocturnePalette.muted)
                        } else {
                            ForEach(library.books) { book in
                                HStack(spacing: 10) {
                                    Image(systemName: "book.closed").foregroundStyle(NocturnePalette.brass)
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(book.title).font(.system(size: 13, design: .serif)).foregroundStyle(NocturnePalette.parchment).lineLimit(1)
                                        Text("\(book.displayFormat) · \(sizeText(library.fileSize(for: book)))").font(.system(size: 10)).foregroundStyle(NocturnePalette.muted)
                                    }
                                    Spacer()
                                    Button(role: .destructive) { library.remove(book) } label: { Image(systemName: "trash").font(.system(size: 13)) }
                                        .accessibilityLabel("Remove \(book.title)")
                                }
                                .padding(.vertical, 5)
                            }
                        }
                        Button(role: .destructive) { confirmDelete = true } label: {
                            Label("Remove All Downloads", systemImage: "trash").frame(maxWidth: .infinity).padding(13)
                                .background(Color.red.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
                        }.disabled(library.books.isEmpty)
                    }

                    settingsSection("BACKUP & RESTORE", subtitle: "Create a local backup containing your library and book files") {
                        Button {
                            do {
                                let archive = try library.createBackupArchive()
                                backupShareURL = archive
                                backupMessage = "Backup created and ready to export: \(archive.lastPathComponent)"
                                backupError = false
                                backupRefresh.toggle()
                            } catch {
                                backupMessage = error.localizedDescription
                                backupError = true
                            }
                        } label: {
                            Label("Create Backup Now", systemImage: "externaldrive.badge.plus")
                                .frame(maxWidth: .infinity).padding(13)
                                .background(NocturnePalette.raised, in: RoundedRectangle(cornerRadius: 10))
                                .foregroundStyle(NocturnePalette.parchment)
                        }
                        if let backupMessage {
                            Text(backupMessage).font(.system(size: 11)).foregroundStyle(backupError ? .red : NocturnePalette.brass)
                        }
                        if let backupShareURL {
                            ShareLink(item: backupShareURL) {
                                Label("Export Latest Backup", systemImage: "square.and.arrow.up")
                                    .frame(maxWidth: .infinity).padding(12)
                                    .background(NocturnePalette.raised, in: RoundedRectangle(cornerRadius: 10))
                                    .foregroundStyle(NocturnePalette.parchment)
                            }
                        }
                        Button { showBackupImporter = true } label: {
                            Label("Restore from Backup ZIP", systemImage: "square.and.arrow.down")
                                .frame(maxWidth: .infinity).padding(12)
                                .background(NocturnePalette.raised, in: RoundedRectangle(cornerRadius: 10))
                                .foregroundStyle(NocturnePalette.parchment)
                        }
                        Text("LOCAL BACKUPS").font(.system(size: 9, weight: .semibold)).tracking(1.5).foregroundStyle(NocturnePalette.brass)
                        if library.backupFolders.isEmpty {
                            Text("No backups created yet.").font(.system(size: 12)).foregroundStyle(NocturnePalette.muted)
                        } else {
                            ForEach(library.backupFolders, id: \.path) { folder in
                                HStack {
                                    Image(systemName: "archivebox").foregroundStyle(NocturnePalette.brass)
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(folder.lastPathComponent).font(.system(size: 12, design: .serif)).foregroundStyle(NocturnePalette.parchment)
                                        Text("Library metadata and copied book files").font(.system(size: 10)).foregroundStyle(NocturnePalette.muted)
                                    }
                                    Spacer()
                                    Button("Restore") { confirmRestore = folder }.font(.system(size: 11, weight: .semibold)).tint(NocturnePalette.brass)
                                    Button("Export") {
                                        do { backupShareURL = try library.createBackupArchive(for: folder); backupMessage = "Selected backup archive is ready to share."; backupError = false }
                                        catch { backupMessage = error.localizedDescription; backupError = true }
                                    }.font(.system(size: 11, weight: .semibold)).tint(NocturnePalette.brass)
                                    Button(role: .destructive) {
                                        do { try library.deleteBackup(at: folder); backupRefresh.toggle() }
                                        catch { backupMessage = error.localizedDescription; backupError = true }
                                    } label: { Image(systemName: "trash") }.accessibilityLabel("Delete backup")
                                }.padding(.vertical, 5)
                            }
                        }
                        Text("Backups include the book files and library metadata. Use Export Latest Backup or Restore from Backup ZIP to move a backup off-device or bring one back.")
                            .font(.system(size: 11)).foregroundStyle(NocturnePalette.muted)
                    }

                    Text("NOCTURNE · YOUR BOOKS ARE STORED LOCALLY")
                        .font(.system(size: 9, weight: .semibold)).tracking(1.5).foregroundStyle(NocturnePalette.muted)
                        .frame(maxWidth: .infinity).padding(.top, 8)
                }.padding(20)
            }
            .background(NocturnePalette.background.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
        }
        .id(backupRefresh)
        .fileImporter(isPresented: $showBackupImporter, allowedContentTypes: [.zip], allowsMultipleSelection: false) { result in
            do {
                guard let url = try result.get().first else { return }
                try library.restoreBackupArchive(at: url)
                backupMessage = "Backup restored successfully."
                backupError = false
                backupRefresh.toggle()
            } catch {
                backupMessage = error.localizedDescription
                backupError = true
            }
        }
        .confirmationDialog("Remove every downloaded book from this device?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Remove All Downloads", role: .destructive) { library.removeAll() }
        }
        .confirmationDialog("Restore this backup? Your current library will be replaced.", isPresented: Binding(get: { confirmRestore != nil }, set: { if !$0 { confirmRestore = nil } }), titleVisibility: .visible) {
            Button("Restore Backup", role: .destructive) {
                if let folder = confirmRestore {
                    do { try library.restoreBackup(at: folder); backupMessage = "Backup restored successfully."; backupError = false }
                    catch { backupMessage = error.localizedDescription; backupError = true }
                    confirmRestore = nil
                }
            }
            Button("Cancel", role: .cancel) { confirmRestore = nil }
        }
    }

    @ViewBuilder
    private func settingsSection<Content: View>(_ title: String, subtitle: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 13) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.system(size: 10, weight: .semibold)).tracking(1.8).foregroundStyle(NocturnePalette.brass)
                Text(subtitle).font(.system(size: 11)).foregroundStyle(NocturnePalette.muted)
            }
            content()
        }
        .padding(16)
        .background(NocturnePalette.panel, in: RoundedRectangle(cornerRadius: 14))
    }

    private func settingsPicker(_ title: String, selection: Binding<String>, options: [(String, String)]) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.system(size: 13)).foregroundStyle(NocturnePalette.parchment)
            Picker(title, selection: selection) {
                ForEach(options.indices, id: \.self) { index in Text(options[index].1).tag(options[index].0) }
            }
            .pickerStyle(.menu)
            .tint(NocturnePalette.brass)
        }
    }
}
extension UTType { static let epub = UTType(filenameExtension: "epub") ?? .data }
