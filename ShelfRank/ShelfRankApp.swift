import SwiftUI
import SwiftData

@main
struct ShelfRankApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(for: Book.self)
    }
}
