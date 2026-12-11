import SwiftUI
import Network

@main
struct BikeNavApp: App {
    init() { LocalNetwork.poke() }
    var body: some Scene {
        WindowGroup { ContentView() }
    }
}

// Browsing for a Bonjour service makes iOS show the "local network" permission prompt
enum LocalNetwork {
    static var browser: NWBrowser?
    static func poke() {
        let b = NWBrowser(for: .bonjour(type: "_bikenav._tcp", domain: nil), using: NWParameters())
        b.start(queue: .main)
        browser = b
    }
}
