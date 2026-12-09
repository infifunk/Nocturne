import SwiftUI
import Foundation

struct CatalogRegistry: Decodable {
    let catalogName: String?
    let sources: [CatalogSource]
}

struct CatalogSource: Decodable, Identifiable, Hashable {
    let id: String
    let name: String
    let type: String
    let catalogURL: URL?
    let enabled: Bool?
    let formatVersion: String?
    let apiBaseURL: URL?
    let searchEndpoint: String?
    let responseFormat: String?
    let contentTypes: [String]?

    var isEnabled: Bool { enabled ?? true }
}

struct Book: Identifiable, Hashable {
    let id: String
    let title: String
    let authors: [String]
    let summary: String
    let coverURL: URL?
    let detailURL: URL?
    let downloadURL: URL?
    let sourceName: String

    var authorLine: String { authors.isEmpty ? "Unknown author" : authors.joined(separator: ", ") }
}

enum NocturnePalette {
    static let background = Color(red: 0.075, green: 0.067, blue: 0.061)
    static let panel = Color(red: 0.12, green: 0.105, blue: 0.09)
    static let raised = Color(red: 0.16, green: 0.135, blue: 0.11)
    static let parchment = Color(red: 0.87, green: 0.81, blue: 0.69)
    static let muted = Color(red: 0.59, green: 0.54, blue: 0.46)
    static let brass = Color(red: 0.72, green: 0.57, blue: 0.32)
    static let burgundy = Color(red: 0.37, green: 0.13, blue: 0.16)
}


struct LocalBook: Identifiable, Codable, Hashable {
    var id: UUID
    var title: String
    var fileName: String
    var fileExtension: String
    var dateAdded: Date
    var lastOpened: Date?
    var progress: Double
    var isPrivate: Bool

    var displayFormat: String { fileExtension.uppercased() }
}

@MainActor
final class LibraryStore: ObservableObject {
    @Published private(set) var books: [LocalBook] = []
    private let fm = FileManager.default
    private var root: URL {
        fm.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("Nocturne/Books", isDirectory: true)
    }
    private var metadataURL: URL { root.appendingPathComponent("library.json") }

    init() { load() }

    func load() {
        do {
            try fm.createDirectory(at: root, withIntermediateDirectories: true)
            let data = try Data(contentsOf: metadataURL)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            books = try decoder.decode([LocalBook].self, from: data)
        } catch {
            books = []
        }
    }

    func importFile(_ source: URL) throws {
        let didAccess = source.startAccessingSecurityScopedResource()
        defer { if didAccess { source.stopAccessingSecurityScopedResource() } }
        let ext = source.pathExtension.lowercased()
        guard ["epub", "pdf", "txt", "cbz", "cbr", "zip"].contains(ext) else {
            throw NSError(domain: "NocturneImport", code: 1, userInfo: [NSLocalizedDescriptionKey: "That file type isn't supported yet. Choose EPUB, PDF, TXT, CBZ, CBR, or ZIP."])
        }
        try fm.createDirectory(at: root, withIntermediateDirectories: true)
        let id = UUID()
        let safeName = source.deletingPathExtension().lastPathComponent
        let destinationName = id.uuidString + "." + ext
        let destination = root.appendingPathComponent(destinationName)
        try fm.copyItem(at: source, to: destination)
        let item = LocalBook(id: id, title: safeName.isEmpty ? "Untitled" : safeName, fileName: destinationName, fileExtension: ext, dateAdded: Date(), lastOpened: nil, progress: 0, isPrivate: false)
        books.insert(item, at: 0)
        try save()
    }

    func fileURL(for book: LocalBook) -> URL { root.appendingPathComponent(book.fileName) }

    func markOpened(_ book: LocalBook) {
        guard let i = books.firstIndex(where: { $0.id == book.id }) else { return }
        books[i].lastOpened = Date()
        try? save()
    }

    func setProgress(_ progress: Double, for book: LocalBook) {
        guard let i = books.firstIndex(where: { $0.id == book.id }) else { return }
        books[i].progress = min(1, max(0, progress))
        try? save()
    }

    func togglePrivate(_ book: LocalBook) {
        guard let i = books.firstIndex(where: { $0.id == book.id }) else { return }
        books[i].isPrivate.toggle()
        try? save()
    }

    func remove(_ book: LocalBook) {
        try? fm.removeItem(at: fileURL(for: book))
        books.removeAll { $0.id == book.id }
        try? save()
    }

    func removeAll() {
        for book in books { try? fm.removeItem(at: fileURL(for: book)) }
        books = []
        try? save()
    }

    var storageBytes: Int64 {
        books.reduce(Int64(0)) { total, book in
            let values = try? fileURL(for: book).resourceValues(forKeys: [.fileSizeKey])
            return total + Int64(values?.fileSize ?? 0)
        }
    }

    private func save() throws {
        try fm.createDirectory(at: root, withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(books)
        try data.write(to: metadataURL, options: .atomic)
    }
}
