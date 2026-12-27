import SwiftUI

@main
struct FreeFetchApp: App {
    @StateObject private var library = DownloadLibrary()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(library)
                .preferredColorScheme(.dark)
        }
    }
}
