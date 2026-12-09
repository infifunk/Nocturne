import SwiftUI

@main
struct NocturneApp: App {
    @StateObject private var catalog = CatalogViewModel()
    @StateObject private var library = LibraryStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(catalog)
                .environmentObject(library)
                .preferredColorScheme(.dark)
        }
    }
}
