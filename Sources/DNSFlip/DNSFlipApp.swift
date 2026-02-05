import SwiftUI

@main
struct DNSFlipApp: App {
    @StateObject private var dnsManager = DNSManager()
    
    var body: some Scene {
        MenuBarExtra {
            MenuBarView(dnsManager: dnsManager)
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "network")
                Text(dnsManager.currentDNSMenuDisplay)
                    .font(.system(.body, design: .monospaced))
            }
        }
        .menuBarExtraStyle(.window)
    }
}
