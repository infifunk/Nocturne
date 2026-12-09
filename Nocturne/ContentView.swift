import SwiftUI
import UniformTypeIdentifiers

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
    @State private var shelfPage = 0
    private let shelfNames = ["Saved for Later", "The Classics", "Graphic Stories"]
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    ScreenHeader(eyebrow: "A quieter kind of escape", title: "Your Library")
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("WELCOME BACK").font(.system(size: 10, weight: .semibold)).tracking(2).foregroundStyle(NocturnePalette.muted)
                            Text("The evening is yours.").font(.system(size: 20, design: .serif)).foregroundStyle(NocturnePalette.parchment)
                        }
                        Spacer()
                        Image(systemName: "moon.stars").font(.system(size: 25)).foregroundStyle(NocturnePalette.brass)
                    }.padding(18).background(NocturnePalette.panel, in: RoundedRectangle(cornerRadius: 18))
                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            Text("YOUR BOOKSHELF").font(.system(size: 11, weight: .semibold)).tracking(2).foregroundStyle(NocturnePalette.brass)
                            Spacer()
                            Text("SHELF \(shelfPage + 1) OF 3").font(.system(size: 9, weight: .medium)).tracking(1.2).foregroundStyle(NocturnePalette.muted)
                        }
                        HStack(spacing: 10) {
                            ForEach(0..<3, id: \.self) { index in
                                RoundedRectangle(cornerRadius: 4).fill(index == shelfPage ? NocturnePalette.brass : NocturnePalette.raised).frame(height: 3)
                            }
                        }
                        ZStack {
                            RoundedRectangle(cornerRadius: 12).fill(NocturnePalette.raised)
                            VStack(spacing: 0) {
                                Spacer()
                                HStack(alignment: .bottom, spacing: 9) {
                                    ForEach(0..<5, id: \.self) { i in
                                        RoundedRectangle(cornerRadius: 3).fill([NocturnePalette.burgundy, Color(red:0.28,green:0.25,blue:0.18), Color(red:0.22,green:0.28,blue:0.23), Color(red:0.38,green:0.29,blue:0.18), Color(red:0.25,green:0.19,blue:0.17)][(i + shelfPage) % 5])
                                            .frame(width: 43, height: CGFloat([132, 150, 120, 142, 128][i]))
                                            .overlay(alignment: .center) { Text("✦").font(.system(size: 12)).foregroundStyle(NocturnePalette.parchment.opacity(0.7)) }
                                    }
                                }.padding(.bottom, 0)
                                Rectangle().fill(NocturnePalette.brass.opacity(0.7)).frame(height: 5)
                                Rectangle().fill(NocturnePalette.panel).frame(height: 13)
                            }.padding(.horizontal, 16)
                        }.frame(height: 190)
                        Text(shelfNames[shelfPage]).font(.system(size: 18, design: .serif)).foregroundStyle(NocturnePalette.parchment)
                        HStack {
                            Button { shelfPage = max(0, shelfPage - 1) } label: { Label("Previous", systemImage: "chevron.left").font(.caption) }.disabled(shelfPage == 0)
                            Spacer()
                            Button { shelfPage = min(2, shelfPage + 1) } label: { Label("Next shelf", systemImage: "chevron.right").font(.caption) }.disabled(shelfPage == 2)
                        }.tint(NocturnePalette.brass)
                    }.padding(18).background(NocturnePalette.panel, in: RoundedRectangle(cornerRadius: 18))
                    EditorialSection(title: "Continue Reading", subtitle: "Pick up where the story paused", symbol: "bookmark")
                    EditorialSection(title: "Recently Added", subtitle: "New arrivals to your collection", symbol: "sparkles")
                    EditorialSection(title: "Reading Progress", subtitle: "Your pages, your pace", symbol: "chart.bar")
                }.padding(20)
            }
            .background(NocturnePalette.background.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
        }
    }
}

struct EditorialSection: View {
    let title: String; let subtitle: String; let symbol: String
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title).font(.system(size: 21, design: .serif)).foregroundStyle(NocturnePalette.parchment)
                Spacer()
                Image(systemName: symbol).foregroundStyle(NocturnePalette.brass)
            }
            Text(subtitle).font(.system(size: 12)).foregroundStyle(NocturnePalette.muted)
            RoundedRectangle(cornerRadius: 12).fill(NocturnePalette.panel).frame(height: 74)
                .overlay(Text("Your reading journey will appear here.").font(.system(size: 12)).foregroundStyle(NocturnePalette.muted))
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
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 18) {
                        ForEach(catalog.discoverBooks) { book in BookTile(book: book) }
                    }
                    if catalog.discoverBooks.isEmpty && !catalog.isLoading {
                        Button("Try again") { Task { await catalog.loadRegistryAndDiscover() } }.tint(NocturnePalette.brass)
                    }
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
                    AsyncImage(url: url) { image in image.resizable().scaledToFill() } placeholder: { Image(systemName: "book.closed").foregroundStyle(NocturnePalette.brass) }
                        .clipShape(RoundedRectangle(cornerRadius: 8))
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
                    TextField("Title, author, or keyword", text: $query)
                        .textInputAutocapitalization(.never).submitLabel(.search)
                        .onSubmit { Task { await catalog.search(query) } }
                    if !query.isEmpty { Button { query = ""; catalog.searchResults = [] } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(NocturnePalette.muted) } }
                }.padding(13).background(NocturnePalette.panel, in: RoundedRectangle(cornerRadius: 12))
                if catalog.isLoading { ProgressView().tint(NocturnePalette.brass) }
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 14) {
                        ForEach(catalog.searchResults) { book in
                            HStack(spacing: 12) {
                                RoundedRectangle(cornerRadius: 5).fill(NocturnePalette.raised).frame(width: 54, height: 74)
                                    .overlay(Image(systemName: "book.closed").foregroundStyle(NocturnePalette.brass))
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(book.title).font(.system(size: 15, design: .serif)).foregroundStyle(NocturnePalette.parchment)
                                    Text(book.authorLine).font(.caption).foregroundStyle(NocturnePalette.muted)
                                    Text(book.sourceName).font(.system(size: 10)).foregroundStyle(NocturnePalette.brass)
                                }
                                Spacer()
                            }
                        }
                    }
                }
                Spacer()
            }.padding(20).background(NocturnePalette.background.ignoresSafeArea()).toolbar(.hidden, for: .navigationBar)
        }
    }
}

struct ImportView: View {
    @State private var showingImporter = false
    @State private var importedName: String?
    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 22) {
                ScreenHeader(eyebrow: "Bring your own stories", title: "Import")
                VStack(spacing: 14) {
                    Image(systemName: "doc.badge.plus").font(.system(size: 42)).foregroundStyle(NocturnePalette.brass)
                    Text("Add a book to Nocturne").font(.system(size: 21, design: .serif)).foregroundStyle(NocturnePalette.parchment)
                    Text("Choose a compatible file from Files. Imported books will be added to your personal library in a later build.").font(.system(size: 13)).foregroundStyle(NocturnePalette.muted).multilineTextAlignment(.center)
                    Button { showingImporter = true } label: { Label("Choose a file", systemImage: "folder").font(.system(size: 14, weight: .semibold)).padding(.horizontal, 22).padding(.vertical, 13).background(NocturnePalette.brass, in: Capsule()).foregroundStyle(NocturnePalette.background) }
                }.frame(maxWidth: .infinity).padding(28).background(NocturnePalette.panel, in: RoundedRectangle(cornerRadius: 18))
                if let importedName { Text("Selected: \(importedName)").font(.caption).foregroundStyle(NocturnePalette.muted) }
                Spacer()
            }.padding(20).background(NocturnePalette.background.ignoresSafeArea()).toolbar(.hidden, for: .navigationBar)
        }
        .fileImporter(isPresented: $showingImporter, allowedContentTypes: [.epub, .pdf, .plainText, .zip, .data], allowsMultipleSelection: false) { result in
            if case .success(let urls) = result { importedName = urls.first?.lastPathComponent }
        }
    }
}

struct SettingsView: View {
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    ScreenHeader(eyebrow: "Make it yours", title: "Settings")
                    settingsGroup("Appearance", rows: [("Seasonal themes", "A little atmosphere for every season", "leaf"), ("Reader appearance", "Type, color, and page style", "textformat")])
                    settingsGroup("Privacy", rows: [("Private Reading", "Keep selected books out of history", "lock")])
                    settingsGroup("Library & Data", rows: [("Backup & Restore", "Protect your library and progress", "externaldrive"), ("Storage", "Manage downloaded books", "internaldrive")])
                    settingsGroup("Catalogs", rows: [("Source registry", "GitHub · Nocturne catalog", "books.vertical")])
                    Text("NOCTURNE · EARLY DEVELOPMENT").font(.system(size: 9, weight: .semibold)).tracking(2).foregroundStyle(NocturnePalette.muted).frame(maxWidth: .infinity).padding(.top, 10)
                }.padding(20)
            }.background(NocturnePalette.background.ignoresSafeArea()).toolbar(.hidden, for: .navigationBar)
        }
    }
    private func settingsGroup(_ title: String, rows: [(String, String, String)]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title.uppercased()).font(.system(size: 10, weight: .semibold)).tracking(1.8).foregroundStyle(NocturnePalette.brass)
            VStack(spacing: 0) {
                ForEach(rows, id: \.0) { row in
                    HStack(spacing: 13) {
                        Image(systemName: row.2).foregroundStyle(NocturnePalette.brass).frame(width: 24)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(row.0).font(.system(size: 15, design: .serif)).foregroundStyle(NocturnePalette.parchment)
                            Text(row.1).font(.system(size: 11)).foregroundStyle(NocturnePalette.muted)
                        }
                        Spacer()
                        Image(systemName: "chevron.right").font(.system(size: 10, weight: .semibold)).foregroundStyle(NocturnePalette.muted)
                    }.padding(14)
                    if row.0 != rows.last?.0 { Divider().overlay(NocturnePalette.muted.opacity(0.2)).padding(.leading, 50) }
                }
            }.background(NocturnePalette.panel, in: RoundedRectangle(cornerRadius: 14))
        }
    }
}

extension UTType {
    static let epub = UTType(filenameExtension: "epub") ?? .data
}
