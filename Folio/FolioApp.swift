import SwiftUI

@main
struct FolioApp: App {
    @StateObject private var library = LibraryStore()
    @StateObject private var auth = AuthManager()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(library)
                .environmentObject(auth)
                .preferredColorScheme(.dark)
                .onOpenURL { url in
                    // Reserved for Folio's non-Firebase integrations (e.g. Steam).
                    NotificationCenter.default.post(name: .folioIncomingURL, object: url)
                }
        }
    }
}

extension Notification.Name {
    static let folioIncomingURL = Notification.Name("folio.incomingURL")
}
