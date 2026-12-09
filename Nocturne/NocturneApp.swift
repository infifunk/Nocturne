import SwiftUI

@main
struct NocturneApp: App {
    @StateObject private var catalog = CatalogViewModel()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(catalog)
                .preferredColorScheme(.dark)
        }
    }
}
