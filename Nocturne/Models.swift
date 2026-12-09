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
