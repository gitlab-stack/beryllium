// beryllium - turn websites into apps on your homescreen
// main app entry point

import SwiftUI

@main
struct BerylliumApp: App {
    @StateObject private var siteStore = SiteStore()

    var body: some Scene {
        WindowGroup {
            // keep handlers inside environmentObject so anything they present
            // can read SiteStore
            ContentView()
                .handleBerylliumURLs()
                .environmentObject(siteStore)
        }
    }
}
