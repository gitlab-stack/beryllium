// shortcuts app integration - an "open site" action that launches a saved site
// in beryllium. a shortcut added to the home screen from the shortcuts app
// opens the app directly, without the "open in beryllium?" prompt that a
// web clip pointing at beryllium:// triggers.

import AppIntents
import Foundation

// a saved site, as the shortcuts app sees it
struct SiteEntity: AppEntity {
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Site"
    static var defaultQuery = SiteQuery()

    let id: UUID
    let name: String
    let urlString: String

    init(site: WebSite) {
        id = site.id
        name = site.name
        urlString = site.urlString
    }

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)", subtitle: "\(urlString)")
    }
}

// lets the shortcuts app list and resolve saved sites
struct SiteQuery: EntityQuery {
    func entities(for identifiers: [UUID]) async throws -> [SiteEntity] {
        (SiteStore.loadSites() ?? [])
            .filter { identifiers.contains($0.id) }
            .map(SiteEntity.init)
    }

    func suggestedEntities() async throws -> [SiteEntity] {
        (SiteStore.loadSites() ?? []).map(SiteEntity.init)
    }
}

struct OpenSiteIntent: AppIntent {
    static var title: LocalizedStringResource = "Open Site"
    static var description = IntentDescription("Opens a saved site in the Beryllium container.")
    static var openAppWhenRun = true

    @Parameter(title: "Site")
    var site: SiteEntity

    static var parameterSummary: some ParameterSummary {
        Summary("Open \(\.$site)")
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        SiteLauncher.shared.open(site.id)
        return .result()
    }
}
