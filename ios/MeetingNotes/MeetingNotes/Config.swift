import Foundation

enum Config {
    #if DEBUG
    // For simulator: localhost works directly
    // For physical device: replace with your Mac's LAN IP (e.g., "http://192.168.1.100:8787")
    static let backendURL = URL(string: "https://meetingnotes-api.personal-2e1.workers.dev")!
    #else
    // Replace with your deployed Workers URL after `wrangler deploy`
    static let backendURL = URL(string: "https://meetingnotes-api.YOUR_SUBDOMAIN.workers.dev")!
    #endif
}
