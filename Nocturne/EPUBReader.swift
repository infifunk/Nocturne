import SwiftUI
import WebKit
import ZIPFoundation
import Foundation

struct EPUBChapter: Identifiable {
    let id: String
    let title: String
    let fileURL: URL
}

struct EPUBPublication {
    let title: String
    let chapters: [EPUBChapter]
    let extractionDirectory: URL
}

enum EPUBReaderError: LocalizedError {
    case invalidArchive
    case missingContainer
    case missingPackage
    case noReadableChapters

    var errorDescription: String? {
        switch self {
        case .invalidArchive: return "This EPUB archive could not be opened."
        case .missingContainer: return "This EPUB is missing its package container."
        case .missingPackage: return "The EPUB package document could not be found."
        case .noReadableChapters: return "No readable chapters were found in this EPUB."
        }
    }
}

private final class EPUBXMLDelegate: NSObject, XMLParserDelegate {
    var rootfilePath: String?
    var title: String?
    var manifest: [String: String] = [:]
    var spine: [String] = [:]
    var orderedSpine: [String] = []
    private var currentElement = ""
    private var currentText = ""

    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?, qualifiedName qName: String?, attributes attributeDict: [String : String] = [:]) {
        currentElement = elementName.lowercased()
        currentText = ""
        if currentElement == "rootfile" {
            rootfilePath = attributeDict["full-path"]
        } else if currentElement == "item" {
            if let id = attributeDict["id"], let href = attributeDict["href"] {
                manifest[id] = href
            }
        } else if currentElement == "itemref", let idref = attributeDict["idref"] {
            orderedSpine.append(idref)
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        currentText += string
    }

    func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName qName: String?) {
        if (qName ?? elementName).lowercased().split(separator: ":").last == "title", title == nil {
            let value = currentText.trimmingCharacters(in: .whitespacesAndNewlines)
            if !value.isEmpty { title = value }
        }
    }
}

enum EPUBLoader {
    static func open(_ source: URL) throws -> EPUBPublication {
        let archive = try Archive(url: source, accessMode: .read)
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Nocturne/EPUBCache", isDirectory: true)
        let destination = base.appendingPathComponent(source.deletingPathExtension().lastPathComponent, isDirectory: true)
        if !FileManager.default.fileExists(atPath: destination.appendingPathComponent("META-INF/container.xml").path) {
            try? FileManager.default.removeItem(at: destination)
            try FileManager.default.createDirectory(at: destination, withIntermediateDirectories: true)

        for entry in archive {
            let path = entry.path.replacingOccurrences(of: "\\", with: "/")
            let parts = path.split(separator: "/")
            guard !path.hasPrefix("/"), !parts.contains(".."), !parts.contains(".") else { continue }
            let target = destination.appendingPathComponent(path).standardizedFileURL
            guard target.path.hasPrefix(destination.standardizedFileURL.path + "/") else { continue }
            if path.hasSuffix("/") {
                try FileManager.default.createDirectory(at: target, withIntermediateDirectories: true)
            } else {
                try FileManager.default.createDirectory(at: target.deletingLastPathComponent(), withIntermediateDirectories: true)
                try archive.extract(entry, to: target)
            }
        }
        }

        let containerURL = destination.appendingPathComponent("META-INF/container.xml")
        guard FileManager.default.fileExists(atPath: containerURL.path) else { throw EPUBReaderError.missingContainer }
        let containerDelegate = EPUBXMLDelegate()
        let containerParser = XMLParser(contentsOf: containerURL)
        containerParser?.delegate = containerDelegate
        guard containerParser?.parse() == true, let packagePath = containerDelegate.rootfilePath else {
            throw EPUBReaderError.invalidArchive
        }

        let packageURL = destination.appendingPathComponent(packagePath).standardizedFileURL
        guard packageURL.path.hasPrefix(destination.standardizedFileURL.path + "/"),
              FileManager.default.fileExists(atPath: packageURL.path) else { throw EPUBReaderError.missingPackage }

        let packageDelegate = EPUBXMLDelegate()
        let packageParser = XMLParser(contentsOf: packageURL)
        packageParser?.delegate = packageDelegate
        guard packageParser?.parse() == true else { throw EPUBReaderError.invalidArchive }

        let opfDirectory = packageURL.deletingLastPathComponent()
        let chapters = packageDelegate.orderedSpine.compactMap { id -> EPUBChapter? in
            guard let href = packageDelegate.manifest[id] else { return nil }
            let decoded = href.removingPercentEncoding ?? href
            let cleanPath = decoded.components(separatedBy: "#").first ?? decoded
            let url = opfDirectory.appendingPathComponent(cleanPath).standardizedFileURL
            guard url.path.hasPrefix(destination.standardizedFileURL.path + "/"),
                  FileManager.default.fileExists(atPath: url.path) else { return nil }
            return EPUBChapter(id: id, title: url.deletingPathExtension().lastPathComponent, fileURL: url)
        }
        guard !chapters.isEmpty else { throw EPUBReaderError.noReadableChapters }
        return EPUBPublication(title: packageDelegate.title ?? source.deletingPathExtension().lastPathComponent,
                               chapters: chapters, extractionDirectory: destination)
    }
}

struct EPUBChapterWebView: UIViewRepresentable {
    let chapterURL: URL
    let readAccessURL: URL
    let fontSize: Double
    let pageColor: String
    let textColor: String
    let typeface: String
    let pageMode: String

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.isOpaque = false
        webView.backgroundColor = .clear
        webView.scrollView.backgroundColor = .clear
        webView.navigationDelegate = context.coordinator
        context.coordinator.update(webView, fontSize: fontSize, pageColor: pageColor, textColor: textColor, typeface: typeface, pageMode: pageMode)
        webView.loadFileURL(chapterURL, allowingReadAccessTo: readAccessURL)
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        context.coordinator.update(webView, fontSize: fontSize, pageColor: pageColor, textColor: textColor, typeface: typeface, pageMode: pageMode)
    }

    final class Coordinator: NSObject, WKNavigationDelegate {
        private var fontSize: Double = 19
        private var pageColor = "dark"
        private var textColor = "default"
        private var typeface = "serif"
        private var pageMode = "scroll"

        func update(_ webView: WKWebView, fontSize: Double, pageColor: String, textColor: String, typeface: String, pageMode: String) {
            self.fontSize = fontSize
            self.pageColor = pageColor
            self.textColor = textColor
            self.typeface = typeface
            self.pageMode = pageMode
            apply(to: webView)
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            apply(to: webView)
        }

        private func apply(to webView: WKWebView) {
            let background: String
            let baseForeground: String
            switch pageColor {
            case "parchment": background = "#e9ddc2"; baseForeground = "#30261d"
            case "night": background = "#08090d"; baseForeground = "#dedbd4"
            default: background = "#17130f"; baseForeground = "#ded6c5"
            }
            let resolvedForeground: String
            switch textColor {
            case "cream": resolvedForeground = "#e8dbc0"
            case "white": resolvedForeground = "#ffffff"
            case "black": resolvedForeground = "#15110d"
            case "sepia": resolvedForeground = "#6e4a2e"
            case "gold": resolvedForeground = "#c7a663"
            default: resolvedForeground = baseForeground
            }
            let family = typeface == "rounded" ? "system-ui, sans-serif" : (typeface == "standard" ? "Arial, sans-serif" : "Georgia, serif")
            let pagination = pageMode == "paged"
                ? "body { column-width: calc(100vw - 48px); column-gap: 24px; height: calc(100vh - 48px); overflow-x: auto; overflow-y: hidden; }"
                : "body { column-width: auto; column-gap: normal; height: auto; overflow-x: hidden; overflow-y: auto; }"
            let css = """
            (function() {
              let style = document.getElementById('nocturne-reader-style');
              if (!style) { style = document.createElement('style'); style.id = 'nocturne-reader-style'; document.head.appendChild(style); }
              style.textContent = 'html,body { background: \(background) !important; color: \(resolvedForeground) !important; } body { font-family: \(family) !important; font-size: \(Int(fontSize))px !important; line-height: 1.65 !important; padding: 1.2em !important; } img,svg,video { max-width: 100% !important; height: auto !important; }' + '\(pagination)';
            })();
            """
            webView.evaluateJavaScript(css, completionHandler: nil)
        }
    }
}

struct EPUBReaderScreen: View {
    @EnvironmentObject private var library: LibraryStore
    @Environment(\.dismiss) private var dismiss
    let book: LocalBook
    @AppStorage("nocturne.reader.fontSize") private var fontSize: Double = 19
    @AppStorage("nocturne.reader.theme") private var pageColor = "dark"
    @AppStorage("nocturne.reader.textColor") private var textColor = "default"
    @AppStorage("nocturne.reader.typeface") private var typeface = "serif"
    @AppStorage("nocturne.reader.pageMode") private var pageMode = "scroll"
    @State private var publication: EPUBPublication?
    @State private var chapterIndex = 0
    @State private var errorMessage: String?
    @State private var showContents = false

    var body: some View {
        NavigationStack {
            Group {
                if let publication, publication.chapters.indices.contains(chapterIndex) {
                    EPUBChapterWebView(chapterURL: publication.chapters[chapterIndex].fileURL,
                                       readAccessURL: publication.extractionDirectory,
                                       fontSize: fontSize, pageColor: pageColor, textColor: textColor, typeface: typeface, pageMode: pageMode)
                        .id(publication.chapters[chapterIndex].id + "-\(Int(fontSize))-\(pageColor)-\(textColor)-\(pageMode)-\(typeface)")
                } else if let errorMessage {
                    ContentUnavailableView("Couldn't open EPUB", systemImage: "book.closed", description: Text(errorMessage))
                } else {
                    ProgressView("Opening book…").tint(NocturnePalette.brass)
                }
            }
            .navigationTitle(publication?.title ?? book.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("Close") { dismiss() }.tint(NocturnePalette.brass) }
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button("Contents", systemImage: "list.bullet") { showContents = true }
                        Section("Text size") {
                            Slider(value: $fontSize, in: 14...32, step: 1)
                            Text("\(Int(fontSize)) pt")
                        }
                        Section("Background color") {
                            Picker("Background color", selection: $pageColor) {
                                Text("Warm dark").tag("dark")
                                Text("Parchment").tag("parchment")
                                Text("Midnight").tag("night")
                            }
                        }
                        Section("Text color") {
                            Picker("Text color", selection: $textColor) {
                                Text("Default").tag("default")
                                Text("Cream").tag("cream")
                                Text("White").tag("white")
                                Text("Black").tag("black")
                                Text("Sepia").tag("sepia")
                                Text("Gold").tag("gold")
                            }
                        }
                        Section("Page navigation") {
                            Picker("Page navigation", selection: $pageMode) {
                                Text("Continuous scroll").tag("scroll")
                                Text("Page by page").tag("paged")
                            }
                        }
                    } label: { Image(systemName: "textformat.size").foregroundStyle(NocturnePalette.brass) }
                }
                ToolbarItemGroup(placement: .bottomBar) {
                    Button { moveChapter(-1) } label: { Image(systemName: "chevron.left") }.disabled(chapterIndex == 0)
                    Spacer()
                    Text(publication.map { "\(chapterIndex + 1) / \($0.chapters.count)" } ?? " ")
                        .font(.system(size: 11, design: .rounded)).foregroundStyle(NocturnePalette.muted)
                    Spacer()
                    Button { moveChapter(1) } label: { Image(systemName: "chevron.right") }
                        .disabled((publication?.chapters.count ?? 0) <= chapterIndex + 1)
                }
            }
            .toolbarBackground(NocturnePalette.background, for: .navigationBar)
            .toolbarBackground(NocturnePalette.background, for: .bottomBar)
        }
        .task {
            do {
                let loaded = try EPUBLoader.open(library.fileURL(for: book))
                publication = loaded
                chapterIndex = min(Int(book.progress * Double(max(loaded.chapters.count - 1, 0))), max(loaded.chapters.count - 1, 0))
                library.markOpened(book)
            } catch { errorMessage = error.localizedDescription }
        }
        .onChange(of: chapterIndex) { _, value in
            if let publication, publication.chapters.count > 1 {
                library.setProgress(Double(value) / Double(publication.chapters.count - 1), for: book)
            }
        }
        .confirmationDialog("Table of Contents", isPresented: $showContents, titleVisibility: .visible) {
            if let chapters = publication?.chapters {
                ForEach(Array(chapters.enumerated()), id: \.offset) { index, chapter in
                    Button(chapter.title) { chapterIndex = index }
                }
            }
        }
    }

    private func moveChapter(_ offset: Int) {
        guard let publication else { return }
        chapterIndex = min(max(chapterIndex + offset, 0), publication.chapters.count - 1)
    }
}
