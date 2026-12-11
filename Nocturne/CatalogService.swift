import Foundation

@MainActor
final class CatalogViewModel: ObservableObject {
    @Published var sources: [CatalogSource] = []
    @Published var discoverBooks: [Book] = []
    @Published var searchResults: [Book] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var registryLoaded = false

    private let registryURL = URL(string: "https://raw.githubusercontent.com/infifunk/Nocturne/main/catalog/sources.json")!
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
            discoverBooks = Array(Dictionary(grouping: loaded, by: \.id).compactMap { $0.value.first }.prefix(60))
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
                    guard let root = source.catalogURL,
                          let url = OPDSParser.searchURL(in: root, term: term) else { return [] }
                    do {
                        let (data, _) = try await session.data(from: url)
                        return OPDSParser.parse(data: data, sourceName: source.name, baseURL: url)
                    } catch { return [] }
                }
            }
            var all: [Book] = []
            for await batch in group { all.append(contentsOf: batch) }
            return all
        }
        searchResults = Array(Dictionary(grouping: found, by: \.id).compactMap { $0.value.first }.prefix(100))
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
        let parser = OPDSParser()
        parser.sourceName = sourceName
        parser.baseURL = baseURL
        let xml = XMLParser(data: data)
        xml.delegate = parser
        xml.parse()
        return parser.books
    }

    static func searchURL(in feedURL: URL, term: String) -> URL? {
        // OPDS search templates are normally discovered in the feed's <link rel="search"> element.
        // A provider without a search template is skipped rather than guessed.
        guard var components = URLComponents(url: feedURL, resolvingAgainstBaseURL: false) else { return nil }
        if components.path.contains("search.opds") {
            components.queryItems = [URLQueryItem(name: "search", value: term)]
            return components.url
        }
        return nil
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
