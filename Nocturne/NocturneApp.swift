import SwiftUI

@main
struct NocturneApp: App {
    @StateObject private var catalog = CatalogViewModel()
    @StateObject private var library = LibraryStore()
    @AppStorage("nocturne.appearance") private var appearance = "dark"

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(catalog)
                .environmentObject(library)
                .preferredColorScheme(appearance == "system" ? nil : (appearance == "light" ? .light : .dark))
        }
    }
}
