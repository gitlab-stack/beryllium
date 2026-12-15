// url scheme handler - opens a saved site when the app is launched from outside:
// beryllium://open?id=<uuid> links (profile web clips) or the shortcuts app's
// "open site" action. both go through SiteLauncher.

import SwiftUI

// shared hand-off point for "open this site" requests. the shortcuts intent
// can run before any view exists (cold launch), so the request is held here
// until ContentView picks it up.
@MainActor
final class SiteLauncher: ObservableObject {
    static let shared = SiteLauncher()
    @Published var pendingSiteID: UUID?

    func open(_ id: UUID) {
        pendingSiteID = id
    }
}

// turns beryllium:// links into open requests; ContentView presents the site
struct URLSchemeModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .onOpenURL { url in
                handleURL(url)
            }
    }

    private func handleURL(_ url: URL) {
        guard url.scheme == "beryllium",
              url.host == "open",
              let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              let idString = components.queryItems?.first(where: { $0.name == "id" })?.value,
              let uuid = UUID(uuidString: idString) else {
            return
        }
        SiteLauncher.shared.open(uuid)
    }
}

extension View {
    // convenience modifier to attach the url scheme handler
    func handleBerylliumURLs() -> some View {
        modifier(URLSchemeModifier())
    }
}
