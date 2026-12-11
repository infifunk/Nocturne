import Foundation

@MainActor
final class CatalogViewModel: ObservableObject {
    @Published var sources: [CatalogSource] = []
    @Published var discoverBooks: [Book] = []
    @Published var searchResults: [Book] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var registryLoaded = false

    private let registryURL = URL(string: "https://raw.githubusercontent.com/infifunk/Nocturne/main/sources.json")!
    private let session: URLSession = {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 18
        config.timeoutIntervalForResource = 30
        return URLSession(configuration: config)
    }()

    func loadRegistryAndDiscover() async {
        guard !isLoading else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            let (data, _) = try await session.data(from: registryURL)
            let registry = try JSONDecoder().decode(CatalogRegistry.self, from: data)
            sources = registry.sources.filter { $0.isEnabled && $0.type.lowercased() == "opds" && $0.catalogURL != nil }
            registryLoaded = true
            let loaded = await withTaskGroup(of: [Book].self, returning: [Book].self) { group in
                for source in sources {
                    group.addTask { [session] in
                        guard let url = source.catalogURL else { return [] }
                        do {
                            let (feed, _) = try await session.data(from: url)
                            return OPDSParser.parse(data: feed, sourceName: source.name, baseURL: url)
                        } catch { return [] }
                    }
                }
                var all: [Book] = []
                for await batch in group { all.append(contentsOf: batch) }
                return all
            }
            discoverBooks = Array(Dictionary(grouping: loaded.filter { Self.isSupportedWesternContent($0) }, by: \.id).compactMap { $0.value.first }.prefix(60))
            if discoverBooks.isEmpty {
                errorMessage = "Sources are connected, but none returned readable book entries. Some catalogs may require a different feed URL."
            }
        } catch {
            errorMessage = "Couldn't load the Nocturne source registry. Check your connection and try again."
        }
    }

    func search(_ query: String) async {
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !term.isEmpty else { searchResults = []; return }
        isLoading = true
        defer { isLoading = false }
        let candidates = sources
        let found = await withTaskGroup(of: [Book].self, returning: [Book].self) { group in
            for source in candidates {
                group.addTask { [session] in
                    guard let root = source.catalogURL else { return [] }
                    do {
                        let (feedData, _) = try await session.data(from: root)
                        guard let url = OPDSParser.searchURL(in: feedData, feedURL: root, term: term) else { return [] }
                        let (data, _) = try await session.data(from: url)
                        return OPDSParser.parse(data: data, sourceName: source.name, baseURL: url)
                    } catch { return [] }
                }
            }
            var all: [Book] = []
            for await batch in group { all.append(contentsOf: batch) }
            return all
        }
        searchResults = Array(Dictionary(grouping: found.filter { Self.isSupportedWesternContent($0) }, by: \.id).compactMap { $0.value.first }.prefix(100))
    }

    private static func isSupportedWesternContent(_ book: Book) -> Bool {
        let text = "\(book.title) \(book.summary)".folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
        let excluded = ["manga", "manhwa", "manhua", "webtoon", "light novel", "anime"]
        return !excluded.contains(where: { text.contains($0) })
    }
}

private extension UInt8 {
    var isASCIIWhitespace: Bool { self == 9 || self == 10 || self == 13 || self == 32 }
}

private final class SearchTemplateParser: NSObject, XMLParserDelegate {
    var template: String?
    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?, qualifiedName qName: String?, attributes attributeDict: [String : String] = [:]) {
        guard elementName.lowercased() == "link",
              (attributeDict["rel"] ?? "").lowercased() == "search" else { return }
        template = attributeDict["template"] ?? attributeDict["href"]
    }
}

private final class OPDSParser: NSObject, XMLParserDelegate {
    private var books: [Book] = []
    private var currentTitle = ""
    private var currentAuthors: [String] = []
    private var currentSummary = ""
    private var currentID = ""
    private var currentCover: URL?
    private var currentDetail: URL?
    private var currentDownload: URL?
    private var currentDownloadFormat: String?
    private var currentText = ""
    private var insideEntry = false
    private var sourceName = ""
    private var baseURL: URL?

    static func parse(data: Data, sourceName: String, baseURL: URL) -> [Book] {
        if let first = data.first(where: { !$0.isASCIIWhitespace }), first == 123 {
            return parseOPDS2(data: data, sourceName: sourceName, baseURL: baseURL)
        }
        let parser = OPDSParser()
        parser.sourceName = sourceName
        parser.baseURL = baseURL
        let xml = XMLParser(data: data)
        xml.delegate = parser
        xml.parse()
        return parser.books
    }

    private static func parseOPDS2(data: Data, sourceName: String, baseURL: URL) -> [Book] {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let publications = root["publications"] as? [[String: Any]] else { return [] }
        return publications.compactMap { publication in
            let metadata = publication["metadata"] as? [String: Any] ?? [:]
            let title = metadata["title"] as? String ?? ""
            guard !title.isEmpty else { return nil }
            let identifier = metadata["identifier"] as? String ?? "\(sourceName):\(title)"
            var authors: [String] = []
            if let values = metadata["author"] as? [[String: Any]] {
                authors = values.compactMap { $0["name"] as? String }
            } else if let values = metadata["authors"] as? [[String: Any]] {
                authors = values.compactMap { $0["name"] as? String }
            } else if let author = metadata["author"] as? String {
                authors = [author]
            }
            let summary = metadata["description"] as? String ?? ""
            var coverURL: URL?
            var detailURL: URL?
            var downloadURL: URL?
            var downloadFormat: String?
            let links = publication["links"] as? [[String: Any]] ?? []
            for link in links {
                guard let href = link["href"] as? String,
                      let url = URL(string: href, relativeTo: baseURL)?.absoluteURL else { continue }
                let rels = (link["rel"] as? [String]) ?? [(link["rel"] as? String ?? "").lowercased()]
                let type = (link["type"] as? String ?? "").lowercased()
                if rels.contains(where: { $0.contains("cover") }) || type.hasPrefix("image/") {
                    if coverURL == nil { coverURL = url }
                } else if rels.contains(where: { $0.contains("acquisition") }) {
                    downloadURL = url
                    switch type {
                    case "application/epub+zip": downloadFormat = "epub"
                    case "application/pdf": downloadFormat = "pdf"
                    case "text/plain": downloadFormat = "txt"
                    case "application/vnd.comicbook+zip", "application/x-cbz": downloadFormat = "cbz"
                    case "application/vnd.comicbook-rar", "application/x-cbr", "application/vnd.rar", "application/x-rar-compressed": downloadFormat = "cbr"
                    case "application/zip": downloadFormat = "zip"
                    default: downloadFormat = nil
                    }
                } else if rels.contains(where: { $0 == "self" || $0 == "alternate" }) {
                    detailURL = url
                }
            }
            if coverURL == nil, let images = publication["images"] as? [[String: Any]],
               let href = images.first?["href"] as? String {
                coverURL = URL(string: href, relativeTo: baseURL)?.absoluteURL
            }
            return Book(id: identifier, title: title, authors: authors, summary: summary,
                        coverURL: coverURL, detailURL: detailURL, downloadURL: downloadURL,
                        downloadFormat: downloadFormat, sourceName: sourceName)
        }
    }

    static func searchURL(in data: Data, feedURL: URL, term: String) -> URL? {
        let allowed = CharacterSet.urlQueryAllowed.subtracting(CharacterSet(charactersIn: "&+"))
        let encoded = term.addingPercentEncoding(withAllowedCharacters: allowed) ?? term
        if let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let links = root["links"] as? [[String: Any]],
           let search = links.first(where: {
               let rels = ($0["rel"] as? [String]) ?? [($0["rel"] as? String ?? "")]
               return rels.contains("search")
           }),
           let template = search["href"] as? String {
            let expanded = template.replacingOccurrences(of: "{searchTerms}", with: encoded)
                .replacingOccurrences(of: "{query}", with: encoded)
            return URL(string: expanded, relativeTo: feedURL)?.absoluteURL
        }

        let searchDelegate = SearchTemplateParser()
        let parser = XMLParser(data: data)
        parser.delegate = searchDelegate
        _ = parser.parse()
        if let template = searchDelegate.template {
            let expanded = template.replacingOccurrences(of: "{searchTerms}", with: encoded)
                .replacingOccurrences(of: "{query}", with: encoded)
            return URL(string: expanded, relativeTo: feedURL)?.absoluteURL
        }

        // Project Gutenberg's published search endpoint uses a query parameter.
        guard var components = URLComponents(url: feedURL, resolvingAgainstBaseURL: false),
              components.path.contains("search.opds") else { return nil }
        components.queryItems = [URLQueryItem(name: "query", value: term)]
        return components.url
    }

    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?, qualifiedName qName: String?, attributes attributeDict: [String : String] = [:]) {
        let name = elementName.lowercased()
        if name == "entry" {
            insideEntry = true
            currentTitle = ""; currentAuthors = []; currentSummary = ""; currentID = ""
            currentCover = nil; currentDetail = nil; currentDownload = nil; currentDownloadFormat = nil
        } else if insideEntry && name == "link", let href = attributeDict["href"], let url = URL(string: href, relativeTo: baseURL)?.absoluteURL {
            let rel = (attributeDict["rel"] ?? "").lowercased()
            let type = (attributeDict["type"] ?? "").lowercased()
            if rel.contains("image") || type.contains("image") { currentCover = url }
            else if rel.contains("acquisition") {
                currentDownload = url
                switch type {
                case "application/epub+zip": currentDownloadFormat = "epub"
                case "application/pdf": currentDownloadFormat = "pdf"
                case "text/plain": currentDownloadFormat = "txt"
                case "application/vnd.comicbook+zip", "application/x-cbz": currentDownloadFormat = "cbz"
                case "application/vnd.comicbook-rar", "application/x-cbr", "application/vnd.rar", "application/x-rar-compressed": currentDownloadFormat = "cbr"
                case "application/zip": currentDownloadFormat = "zip"
                default: currentDownloadFormat = nil
                }
            }
            else if rel.isEmpty || rel == "alternate" { currentDetail = url }
        }
        currentText = ""
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) { currentText += string }

    func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName qName: String?) {
        let name = elementName.lowercased()
        let value = currentText.trimmingCharacters(in: .whitespacesAndNewlines)
        if insideEntry {
            switch name {
            case "title": if !value.isEmpty { currentTitle = value }
            case "name": if !value.isEmpty { currentAuthors.append(value) }
            case "summary", "content": if !value.isEmpty { currentSummary = value }
            case "id": if !value.isEmpty { currentID = value }
            case "entry":
                if !currentTitle.isEmpty {
                    books.append(Book(id: currentID.isEmpty ? "\(sourceName):\(currentTitle)" : currentID,
                                      title: currentTitle, authors: currentAuthors, summary: currentSummary,
                                      coverURL: currentCover, detailURL: currentDetail, downloadURL: currentDownload,
                                      downloadFormat: currentDownloadFormat, sourceName: sourceName))
                }
                insideEntry = false
            default: break
            }
        }
        currentText = ""
    }
}
