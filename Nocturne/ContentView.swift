import SwiftUI
import UniformTypeIdentifiers
import PDFKit
import QuickLook

struct RootView: View {
    @EnvironmentObject private var catalog: CatalogViewModel
    @State private var selectedTab = AppTab.library
    var body: some View {
        TabView(selection: $selectedTab) {
            LibraryView().tabItem { Label("Library", systemImage: "books.vertical") }.tag(AppTab.library)
            DiscoverView().tabItem { Label("Discover", systemImage: "sparkle.magnifyingglass") }.tag(AppTab.discover)
            ImportView().tabItem { Label("Import", systemImage: "square.and.arrow.down") }.tag(AppTab.importBook)
            SearchView().tabItem { Label("Search", systemImage: "magnifyingglass") }.tag(AppTab.search)
            SettingsView().tabItem { Label("Settings", systemImage: "slider.horizontal.3") }.tag(AppTab.settings)
        }
        .tint(NocturnePalette.brass)
        .task { await catalog.loadRegistryAndDiscover() }
    }
}
enum AppTab: Hashable { case library, discover, importBook, search, settings }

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
        .sheet(item: $selectedBook) { book in ReaderScreen(book: book) }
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
    let book: Book
    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            ZStack {
                RoundedRectangle(cornerRadius: 8).fill(NocturnePalette.raised)
                if let url = book.coverURL {
                    AsyncImage(url: url) { image in image.resizable().scaledToFill() } placeholder: { Image(systemName: "book.closed").foregroundStyle(NocturnePalette.brass) }.clipShape(RoundedRectangle(cornerRadius: 8))
                } else { Image(systemName: "book.closed").font(.system(size: 35)).foregroundStyle(NocturnePalette.brass) }
            }.frame(height: 178)
            Text(book.title).font(.system(size: 14, weight: .medium, design: .serif)).foregroundStyle(NocturnePalette.parchment).lineLimit(2)
            Text(book.authorLine).font(.system(size: 11)).foregroundStyle(NocturnePalette.muted).lineLimit(1)
            Text(book.sourceName.uppercased()).font(.system(size: 8, weight: .semibold)).tracking(1).foregroundStyle(NocturnePalette.brass)
        }
    }
}

struct SearchView: View {
    @EnvironmentObject private var catalog: CatalogViewModel
    @State private var query = ""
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
                                }; Spacer()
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
    @State private var loadError: String?
    private var pageBackground: Color {
        switch readerTheme {
        case "parchment": return Color(red: 0.91, green: 0.86, blue: 0.75)
        case "night": return Color(red: 0.025, green: 0.025, blue: 0.035)
        default: return NocturnePalette.background
        }
    }
    private var pageForeground: Color { readerTheme == "parchment" ? Color(red: 0.20, green: 0.16, blue: 0.12) : Color(red: 0.88, green: 0.85, blue: 0.79) }
    private var textDesign: Font.Design { readerTypeface == "rounded" ? .rounded : (readerTypeface == "standard" ? .default : .serif) }
    var body: some View {
        NavigationStack {
            Group {
                if book.fileExtension == "pdf" {
                    PDFReaderView(url: library.fileURL(for: book))
                } else if book.fileExtension == "txt" {
                    ScrollView {
                        Text(text).font(.system(size: fontSize, design: textDesign)).foregroundStyle(pageForeground).lineSpacing(8).frame(maxWidth: .infinity, alignment: .leading).padding(22)
                    }.background(pageBackground)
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
                        Section("Page color") { Picker("Page color", selection: $readerTheme) { Text("Warm dark").tag("dark"); Text("Parchment").tag("parchment"); Text("Midnight").tag("night") } }
                    } label: { Image(systemName: "textformat.size").foregroundStyle(NocturnePalette.brass) } }
                }
            }
            .toolbarBackground(NocturnePalette.background, for: .navigationBar)
        }
        .task {
            library.markOpened(book)
            if book.fileExtension == "txt" {
                do { text = try String(contentsOf: library.fileURL(for: book), encoding: .utf8) }
                catch { loadError = error.localizedDescription }
            }
        }
    }
}

struct PDFReaderView: UIViewRepresentable {
    let url: URL
    func makeUIView(context: Context) -> PDFView {
        let view = PDFView()
        view.autoScales = true
        view.displayMode = .singlePageContinuous
        view.displayDirection = .vertical
        view.backgroundColor = UIColor(red: 0.075, green: 0.067, blue: 0.061, alpha: 1)
        view.document = PDFDocument(url: url)
        return view
    }
    func updateUIView(_ uiView: PDFView, context: Context) {}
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
    @State private var confirmDelete = false
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    ScreenHeader(eyebrow: "Make it yours", title: "Settings")
                    VStack(alignment: .leading, spacing: 10) {
                        Text("LIBRARY STORAGE").font(.system(size: 10, weight: .semibold)).tracking(1.8).foregroundStyle(NocturnePalette.brass)
                        HStack { Label("Books stored on device", systemImage: "internaldrive"); Spacer(); Text(ByteCountFormatter.string(fromByteCount: library.storageBytes, countStyle: .file)).foregroundStyle(NocturnePalette.brass) }.font(.system(size: 13)).foregroundStyle(NocturnePalette.parchment).padding(14).background(NocturnePalette.panel, in: RoundedRectangle(cornerRadius: 12))
                        HStack { Text("Imported books"); Spacer(); Text("\(library.books.count)").foregroundStyle(NocturnePalette.brass) }.font(.system(size: 13)).foregroundStyle(NocturnePalette.parchment).padding(14).background(NocturnePalette.panel, in: RoundedRectangle(cornerRadius: 12))
                        Button(role: .destructive) { confirmDelete = true } label: { Label("Remove All Books", systemImage: "trash").frame(maxWidth: .infinity).padding(14).background(Color.red.opacity(0.12), in: RoundedRectangle(cornerRadius: 12)) }.disabled(library.books.isEmpty)
                    }
                    Text("NOCTURNE · YOUR BOOKS ARE STORED LOCALLY").font(.system(size: 9, weight: .semibold)).tracking(1.5).foregroundStyle(NocturnePalette.muted).frame(maxWidth: .infinity).padding(.top, 10)
                }.padding(20)
            }.background(NocturnePalette.background.ignoresSafeArea()).toolbar(.hidden, for: .navigationBar)
        }.confirmationDialog("Remove every imported book from this device?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Remove All Books", role: .destructive) { library.removeAll() }
        }
    }
}
extension UTType { static let epub = UTType(filenameExtension: "epub") ?? .data }
