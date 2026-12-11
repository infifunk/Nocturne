import SwiftUI
import Foundation
import ZIPFoundation
import UIKit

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
    let downloadFormat: String?
    let sourceName: String

    var authorLine: String { authors.isEmpty ? "Unknown author" : authors.joined(separator: ", ") }
}

enum NocturnePalette {
    private static var appearance: String { UserDefaults.standard.string(forKey: "nocturne.appearance") ?? "dark" }
    private static var isLight: Bool {
        if appearance == "light" { return true }
        if appearance == "system" { return UITraitCollection.current.userInterfaceStyle == .light }
        return false
    }
    private static var activeTheme: String {
        let saved = UserDefaults.standard.string(forKey: "nocturne.theme") ?? "automatic"
        guard saved == "automatic" else { return saved }
        let month = Calendar.current.component(.month, from: Date())
        switch month {
        case 12, 1, 2: return "winter"
        case 3, 4, 5: return "spring"
        case 6, 7, 8: return "summer"
        default: return "autumn"
        }
    }
    static var background: Color {
        if isLight { return Color(red: 0.94, green: 0.91, blue: 0.85) }
        switch activeTheme {
        case "winter": return Color(red: 0.055, green: 0.075, blue: 0.105)
        case "spring": return Color(red: 0.095, green: 0.075, blue: 0.075)
        case "summer": return Color(red: 0.055, green: 0.085, blue: 0.075)
        case "autumn": return Color(red: 0.105, green: 0.065, blue: 0.045)
        case "christmas": return Color(red: 0.035, green: 0.075, blue: 0.055)
        default: return Color(red: 0.075, green: 0.067, blue: 0.061)
        }
    }
    static var panel: Color {
        if isLight { return Color(red: 0.99, green: 0.97, blue: 0.92) }
        switch activeTheme {
        case "winter": return Color(red: 0.09, green: 0.12, blue: 0.16)
        case "spring": return Color(red: 0.15, green: 0.105, blue: 0.11)
        case "summer": return Color(red: 0.085, green: 0.13, blue: 0.11)
        case "autumn": return Color(red: 0.16, green: 0.095, blue: 0.065)
        case "christmas": return Color(red: 0.085, green: 0.13, blue: 0.095)
        default: return Color(red: 0.12, green: 0.105, blue: 0.09)
        }
    }
    static var raised: Color {
        if isLight { return Color(red: 0.88, green: 0.83, blue: 0.74) }
        switch activeTheme {
        case "winter": return Color(red: 0.14, green: 0.18, blue: 0.23)
        case "spring": return Color(red: 0.20, green: 0.14, blue: 0.14)
        case "summer": return Color(red: 0.13, green: 0.19, blue: 0.15)
        case "autumn": return Color(red: 0.22, green: 0.13, blue: 0.085)
        case "christmas": return Color(red: 0.13, green: 0.19, blue: 0.14)
        default: return Color(red: 0.16, green: 0.135, blue: 0.11)
        }
    }
    static var parchment: Color { isLight ? Color(red: 0.20, green: 0.16, blue: 0.12) : Color(red: 0.87, green: 0.81, blue: 0.69) }
    static var muted: Color {
        if isLight { return Color(red: 0.40, green: 0.35, blue: 0.29) }
        switch activeTheme {
        case "winter": return Color(red: 0.58, green: 0.65, blue: 0.72)
        case "spring": return Color(red: 0.68, green: 0.54, blue: 0.52)
        case "summer": return Color(red: 0.53, green: 0.66, blue: 0.57)
        case "autumn": return Color(red: 0.70, green: 0.53, blue: 0.38)
        case "christmas": return Color(red: 0.57, green: 0.68, blue: 0.57)
        default: return Color(red: 0.59, green: 0.54, blue: 0.46)
        }
    }
    static var brass: Color {
        if isLight { return Color(red: 0.43, green: 0.30, blue: 0.13) }
        switch activeTheme {
        case "winter": return Color(red: 0.65, green: 0.76, blue: 0.86)
        case "spring": return Color(red: 0.79, green: 0.59, blue: 0.56)
        case "summer": return Color(red: 0.78, green: 0.72, blue: 0.42)
        case "autumn": return Color(red: 0.82, green: 0.49, blue: 0.25)
        case "christmas": return Color(red: 0.84, green: 0.70, blue: 0.38)
        default: return Color(red: 0.72, green: 0.57, blue: 0.32)
        }
    }
    static var burgundy: Color {
        switch activeTheme {
        case "winter": return Color(red: 0.22, green: 0.29, blue: 0.40)
        case "spring": return Color(red: 0.48, green: 0.23, blue: 0.27)
        case "summer": return Color(red: 0.18, green: 0.35, blue: 0.27)
        case "autumn": return Color(red: 0.48, green: 0.20, blue: 0.10)
        case "christmas": return Color(red: 0.42, green: 0.10, blue: 0.14)
        default: return Color(red: 0.37, green: 0.13, blue: 0.16)
        }
    }
}mport SwiftUI
import Foundation
import ZIPFoundation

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
    private static var isLight: Bool { UserDefaults.standard.string(forKey: "nocturne.appearance") == "light" }
    private static var activeTheme: String {
        let saved = UserDefaults.standard.string(forKey: "nocturne.theme") ?? "automatic"
        guard saved == "automatic" else { return saved }
        let month = Calendar.current.component(.month, from: Date())
        switch month {
        case 12, 1, 2: return "winter"
        case 3, 4, 5: return "spring"
        case 6, 7, 8: return "summer"
        default: return "autumn"
        }
    }
    static var background: Color {
        if isLight { return Color(red: 0.94, green: 0.91, blue: 0.85) }
        switch activeTheme {
        case "christmas": return Color(red: 0.055, green: 0.075, blue: 0.065)
        case "spring": return Color(red: 0.105, green: 0.085, blue: 0.085)
        case "summer": return Color(red: 0.085, green: 0.085, blue: 0.075)
        default: return Color(red: 0.075, green: 0.067, blue: 0.061)
        }
    }
    static var panel: Color {
        if isLight { return Color(red: 0.99, green: 0.97, blue: 0.92) }
        return activeTheme == "christmas" ? Color(red: 0.10, green: 0.14, blue: 0.11) : Color(red: 0.12, green: 0.105, blue: 0.09)
    }
    static var raised: Color { isLight ? Color(red: 0.88, green: 0.83, blue: 0.74) : Color(red: 0.16, green: 0.135, blue: 0.11) }
    static var parchment: Color { isLight ? Color(red: 0.20, green: 0.16, blue: 0.12) : Color(red: 0.87, green: 0.81, blue: 0.69) }
    static var muted: Color { isLight ? Color(red: 0.40, green: 0.35, blue: 0.29) : Color(red: 0.59, green: 0.54, blue: 0.46) }
    static var brass: Color {
        if isLight { return Color(red: 0.43, green: 0.30, blue: 0.13) }
        switch activeTheme {
        case "christmas": return Color(red: 0.78, green: 0.68, blue: 0.39)
        case "spring": return Color(red: 0.72, green: 0.56, blue: 0.48)
        case "summer": return Color(red: 0.78, green: 0.63, blue: 0.36)
        default: return Color(red: 0.72, green: 0.57, blue: 0.32)
        }
    }
    static var burgundy: Color { Color(red: 0.37, green: 0.13, blue: 0.16) }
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
    var isFavorite: Bool? = nil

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
    private var backupRoot: URL {
        fm.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("Nocturne/Backups", isDirectory: true)
    }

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
        let item = LocalBook(id: id, title: safeName.isEmpty ? "Untitled" : safeName, fileName: destinationName, fileExtension: ext, dateAdded: Date(), lastOpened: nil, progress: 0, isPrivate: UserDefaults.standard.bool(forKey: "nocturne.privateReadingDefault"))
        books.insert(item, at: 0)
        try save()
    }

    func downloadAndImport(_ remoteURL: URL, title: String, preferredExtension: String?) async throws {
        let (temporaryURL, response) = try await URLSession.shared.download(from: remoteURL)
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw NSError(domain: "NocturneDownload", code: http.statusCode, userInfo: [NSLocalizedDescriptionKey: "The source returned HTTP \(http.statusCode)."])
        }
        let urlExtension = remoteURL.pathExtension.lowercased()
        let ext = (preferredExtension?.lowercased().isEmpty == false ? preferredExtension!.lowercased() : urlExtension)
        guard ["epub", "pdf", "txt", "cbz", "cbr", "zip"].contains(ext) else {
            throw NSError(domain: "NocturneDownload", code: 1, userInfo: [NSLocalizedDescriptionKey: "The source did not provide a supported book or comic file."])
        }
        try fm.createDirectory(at: root, withIntermediateDirectories: true)
        let id = UUID()
        let destinationName = id.uuidString + "." + ext
        let destination = root.appendingPathComponent(destinationName)
        try fm.moveItem(at: temporaryURL, to: destination)
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let item = LocalBook(id: id, title: cleanTitle.isEmpty ? "Untitled" : cleanTitle,
                             fileName: destinationName, fileExtension: ext, dateAdded: Date(),
                             lastOpened: nil, progress: 0,
                             isPrivate: UserDefaults.standard.bool(forKey: "nocturne.privateReadingDefault"))
        books.insert(item, at: 0)
        do { try save() }
        catch {
            books.removeAll { $0.id == id }
            try? fm.removeItem(at: destination)
            throw error
        }
    }

    func fileURL(for book: LocalBook) -> URL { root.appendingPathComponent(book.fileName) }

    func markOpened(_ book: LocalBook) {
        guard let i = books.firstIndex(where: { $0.id == book.id }) else { return }
        guard !books[i].isPrivate else { return }
        books[i].lastOpened = Date()
        try? save()
    }

    func setProgress(_ progress: Double, for book: LocalBook) {
        guard let i = books.firstIndex(where: { $0.id == book.id }), !books[i].isPrivate else { return }
        books[i].progress = min(1, max(0, progress))
        try? save()
    }

    func togglePrivate(_ book: LocalBook) {
        guard let i = books.firstIndex(where: { $0.id == book.id }) else { return }
        books[i].isPrivate.toggle()
        if books[i].isPrivate { books[i].lastOpened = nil; books[i].progress = 0 }
        try? save()
    }

    func toggleFavorite(_ book: LocalBook) {
        guard let i = books.firstIndex(where: { $0.id == book.id }) else { return }
        books[i].isFavorite = !(books[i].isFavorite ?? false)
        try? save()
    }

    private func removeReaderCache(for book: LocalBook) {
        let cacheName = URL(fileURLWithPath: book.fileName).deletingPathExtension().lastPathComponent
        let support = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let caches = fm.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        try? fm.removeItem(at: support.appendingPathComponent("Nocturne/EPUBCache/\(cacheName)", isDirectory: true))
        try? fm.removeItem(at: caches.appendingPathComponent("Nocturne/ComicPages/\(cacheName)", isDirectory: true))
    }

    func remove(_ book: LocalBook) {
        try? fm.removeItem(at: fileURL(for: book))
        removeReaderCache(for: book)
        books.removeAll { $0.id == book.id }
        try? save()
    }

    func removeAll() {
        for book in books {
            try? fm.removeItem(at: fileURL(for: book))
            removeReaderCache(for: book)
        }
        books = []
        try? save()
    }

    func fileSize(for book: LocalBook) -> Int64 {
        let values = try? fileURL(for: book).resourceValues(forKeys: [.fileSizeKey])
        return Int64(values?.fileSize ?? 0)
    }

    var storageBytes: Int64 { books.reduce(Int64(0)) { $0 + fileSize(for: $1) } }

    var backupFolders: [URL] {
        let urls = (try? fm.contentsOfDirectory(at: backupRoot, includingPropertiesForKeys: [.creationDateKey], options: [.skipsHiddenFiles])) ?? []
        return urls.filter { $0.hasDirectoryPath }.sorted { $0.lastPathComponent > $1.lastPathComponent }
    }

    func createBackup() throws -> URL {
        try fm.createDirectory(at: backupRoot, withIntermediateDirectories: true)
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        let destination = backupRoot.appendingPathComponent("Nocturne-\(formatter.string(from: Date()))", isDirectory: true)
        try fm.createDirectory(at: destination, withIntermediateDirectories: true)
        let filesFolder = destination.appendingPathComponent("Books", isDirectory: true)
        try fm.createDirectory(at: filesFolder, withIntermediateDirectories: true)
        do {
            for book in books {
                let source = fileURL(for: book)
                guard fm.fileExists(atPath: source.path) else {
                    throw NSError(domain: "NocturneBackup", code: 1, userInfo: [NSLocalizedDescriptionKey: "Cannot back up missing book file: \(book.title)"])
                }
                try fm.copyItem(at: source, to: filesFolder.appendingPathComponent(book.fileName))
            }
        } catch {
            try? fm.removeItem(at: destination)
            throw error
        }
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        try encoder.encode(books).write(to: destination.appendingPathComponent("library.json"), options: .atomic)
        return destination
    }

    func restoreBackup(at folder: URL) throws {
        let manifest = folder.appendingPathComponent("library.json")
        let filesFolder = folder.appendingPathComponent("Books", isDirectory: true)
        let data = try Data(contentsOf: manifest)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let restored = try decoder.decode([LocalBook].self, from: data)
        for item in restored {
            let source = filesFolder.appendingPathComponent(item.fileName)
            guard fm.fileExists(atPath: source.path) else {
                throw NSError(domain: "NocturneBackup", code: 2, userInfo: [NSLocalizedDescriptionKey: "Backup is missing the book file: \(item.title)"])
            }
        }
        try fm.createDirectory(at: root, withIntermediateDirectories: true)
        for old in books { try? fm.removeItem(at: fileURL(for: old)) }
        for item in restored {
            let source = filesFolder.appendingPathComponent(item.fileName)
            let destination = root.appendingPathComponent(item.fileName)
            if fm.fileExists(atPath: destination.path) { try fm.removeItem(at: destination) }
            try fm.copyItem(at: source, to: destination)
        }
        books = restored
        try save()
    }

    func createBackupArchive() throws -> URL {
        let folder = try createBackup()
        return try createBackupArchive(for: folder)
    }

    func createBackupArchive(for folder: URL) throws -> URL {
        let archiveURL = backupRoot.appendingPathComponent(folder.lastPathComponent + ".zip")
        if fm.fileExists(atPath: archiveURL.path) { try fm.removeItem(at: archiveURL) }
        try fm.zipItem(at: folder, to: archiveURL, shouldKeepParent: true)
        return archiveURL
    }

    func restoreBackupArchive(at archiveURL: URL) throws {
        let didAccess = archiveURL.startAccessingSecurityScopedResource()
        defer { if didAccess { archiveURL.stopAccessingSecurityScopedResource() } }
        let temporary = fm.temporaryDirectory.appendingPathComponent("Nocturne-Restore-" + UUID().uuidString, isDirectory: true)
        try fm.createDirectory(at: temporary, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: temporary) }
        try fm.unzipItem(at: archiveURL, to: temporary)
        let directManifest = temporary.appendingPathComponent("library.json")
        let backupFolder: URL
        if fm.fileExists(atPath: directManifest.path) {
            backupFolder = temporary
        } else {
            let folders = (try? fm.contentsOfDirectory(at: temporary, includingPropertiesForKeys: nil)) ?? []
            guard let folder = folders.first(where: { fm.fileExists(atPath: $0.appendingPathComponent("library.json").path) }) else {
                throw NSError(domain: "NocturneBackup", code: 3, userInfo: [NSLocalizedDescriptionKey: "This ZIP does not contain a valid Nocturne backup."])
            }
            backupFolder = folder
        }
        try restoreBackup(at: backupFolder)
    }

    func deleteBackup(at folder: URL) throws {
        try fm.removeItem(at: folder)
        let archive = backupRoot.appendingPathComponent(folder.lastPathComponent + ".zip")
        if fm.fileExists(atPath: archive.path) { try fm.removeItem(at: archive) }
    }

    private func save() throws {
        try fm.createDirectory(at: root, withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(books)
        try data.write(to: metadataURL, options: .atomic)
    }
}
