import SwiftUI
import ZIPFoundation
import Unrar

enum ComicArchiveError: LocalizedError {
    case invalidArchive
    case noPages
    case encryptedRAR
    case unsupportedMultiVolumeRAR

    var errorDescription: String? {
        switch self {
        case .invalidArchive: return "This comic archive could not be opened."
        case .noPages: return "No image pages were found in this comic archive."
        case .encryptedRAR: return "This CBR is password-protected. Password entry is not supported yet."
        case .unsupportedMultiVolumeRAR: return "This CBR is part of a multi-volume RAR set, which is not supported yet."
        }
    }
}

enum CBZLoader {
    static func extractPages(from source: URL) throws -> [URL] {
        let archive = try ZIPFoundation.Archive(url: source, accessMode: .read)
        let supported = ["jpg", "jpeg", "png", "webp", "gif", "heic"]
        let entries = archive.filter { entry in
            let ext = URL(fileURLWithPath: entry.path).pathExtension.lowercased()
            return supported.contains(ext) && !entry.path.hasPrefix("/")
                && !entry.path.split(separator: "/").contains("..")
        }.sorted { $0.path.localizedStandardCompare($1.path) == .orderedAscending }
        guard !entries.isEmpty else { throw ComicArchiveError.noPages }

        let cache = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Nocturne/ComicPages/" + source.deletingPathExtension().lastPathComponent, isDirectory: true)
        let cachedPages = (try? FileManager.default.contentsOfDirectory(at: cache, includingPropertiesForKeys: nil))?.filter { supported.contains($0.pathExtension.lowercased()) }.sorted { $0.lastPathComponent < $1.lastPathComponent } ?? []
        if !cachedPages.isEmpty { return cachedPages }
        try FileManager.default.createDirectory(at: cache, withIntermediateDirectories: true)
        var result: [URL] = []
        for (index, entry) in entries.enumerated() {
            let ext = URL(fileURLWithPath: entry.path).pathExtension.lowercased()
            let destination = cache.appendingPathComponent(String(format: "%05d.%@", index, ext))
            try archive.extract(entry, to: destination)
            result.append(destination)
        }
        return result
    }

    static func extractRARPages(from source: URL) throws -> [URL] {
        let archive = try Unrar.Archive(fileURL: source)
        if archive.isVolume { throw ComicArchiveError.unsupportedMultiVolumeRAR }
        let entries = try archive.entries().filter { entry in
            let ext = URL(fileURLWithPath: entry.fileName).pathExtension.lowercased()
            return !entry.directory && ["jpg", "jpeg", "png", "webp", "gif", "heic"].contains(ext)
        }.sorted { $0.fileName.localizedStandardCompare($1.fileName) == .orderedAscending }
        guard !entries.isEmpty else { throw ComicArchiveError.noPages }
        if entries.contains(where: { $0.encrypted }) { throw ComicArchiveError.encryptedRAR }

        let cache = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Nocturne/ComicPages/" + source.deletingPathExtension().lastPathComponent, isDirectory: true)
        let cachedPages = (try? FileManager.default.contentsOfDirectory(at: cache, includingPropertiesForKeys: nil))?.filter { ["jpg", "jpeg", "png", "webp", "gif", "heic"].contains($0.pathExtension.lowercased()) }.sorted { $0.lastPathComponent < $1.lastPathComponent } ?? []
        if !cachedPages.isEmpty { return cachedPages }
        try FileManager.default.createDirectory(at: cache, withIntermediateDirectories: true)
        var result: [URL] = []
        for (index, entry) in entries.enumerated() {
            let ext = URL(fileURLWithPath: entry.fileName).pathExtension.lowercased()
            let destination = cache.appendingPathComponent(String(format: "%05d.%@", index, ext))
            let data = try archive.extract(entry)
            try data.write(to: destination, options: .atomic)
            result.append(destination)
        }
        return result
    }
}

struct CBZReaderScreen: View {
    @EnvironmentObject private var library: LibraryStore
    @Environment(\.dismiss) private var dismiss
    let book: LocalBook
    @State private var pages: [URL] = []
    @State private var pageIndex = 0
    @State private var errorMessage: String?
    @State private var zoom: CGFloat = 1

    var body: some View {
        NavigationStack {
            Group {
                if !pages.isEmpty {
                    TabView(selection: $pageIndex) {
                        ForEach(Array(pages.enumerated()), id: \.offset) { index, url in
                            ComicPageView(url: url)
                                .tag(index)
                                .background(Color.black)
                        }
                    }
                    .tabViewStyle(.page(indexDisplayMode: .never))
                    .background(Color.black)
                } else if let errorMessage {
                    ContentUnavailableView("Couldn't open comic", systemImage: "rectangle.stack", description: Text(errorMessage))
                } else {
                    ProgressView("Preparing comic pages…").tint(NocturnePalette.brass)
                }
            }
            .navigationTitle(book.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("Close") { dismiss() }.tint(NocturnePalette.brass) }
                ToolbarItem(placement: .principal) {
                    Text(pages.isEmpty ? "" : "PAGE \(pageIndex + 1) OF \(pages.count)")
                        .font(.system(size: 10, weight: .semibold)).tracking(1.2).foregroundStyle(NocturnePalette.parchment)
                }
            }
            .toolbarBackground(.black, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
        }
        .task {
            do {
                let archiveURL = library.fileURL(for: book)
                pages = book.fileExtension == "cbr"
                    ? try CBZLoader.extractRARPages(from: archiveURL)
                    : try CBZLoader.extractPages(from: archiveURL)
                pageIndex = min(Int(book.progress * Double(max(pages.count - 1, 0))), max(pages.count - 1, 0))
                library.markOpened(book)
            } catch { errorMessage = error.localizedDescription }
        }
        .onChange(of: pageIndex) { _, value in
            if pages.count > 1 { library.setProgress(Double(value) / Double(pages.count - 1), for: book) }
        }
    }
}

private struct ComicPageView: View {
    let url: URL
    @State private var scale: CGFloat = 1
    @State private var lastScale: CGFloat = 1

    var body: some View {
        GeometryReader { geometry in
            if let image = UIImage(contentsOfFile: url.path) {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: geometry.size.width, height: geometry.size.height)
                    .scaleEffect(scale)
                    .gesture(MagnificationGesture()
                        .onChanged { value in scale = min(max(lastScale * value, 1), 4) }
                        .onEnded { _ in lastScale = scale })
                    .onTapGesture(count: 2) { withAnimation(.spring()) { scale = 1; lastScale = 1 } }
            } else {
                ContentUnavailableView("Image unavailable", systemImage: "photo")
            }
        }
    }
}
