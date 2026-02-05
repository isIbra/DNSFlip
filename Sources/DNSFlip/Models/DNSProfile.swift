import Foundation

struct DNSProfile: Identifiable, Codable, Equatable {
    let id: UUID
    let name: String
    let servers: [String]
    let isCustom: Bool
    let icon: String
    
    init(id: UUID = UUID(), name: String, servers: [String], isCustom: Bool = false, icon: String = "network") {
        self.id = id
        self.name = name
        self.servers = servers
        self.isCustom = isCustom
        self.icon = icon
    }
    
    var displayName: String {
        if servers.isEmpty {
            return name
        }
        return "\(name) (\(servers.first ?? ""))"
    }
    
    var serversString: String {
        servers.joined(separator: ", ")
    }
    
    static let presets: [DNSProfile] = [
        DNSProfile(
            name: "Cloudflare",
            servers: ["1.1.1.1", "1.0.0.1"],
            icon: "bolt.fill"
        ),
        DNSProfile(
            name: "Google",
            servers: ["8.8.8.8", "8.8.4.4"],
            icon: "magnifyingglass"
        ),
        DNSProfile(
            name: "Quad9",
            servers: ["9.9.9.9", "149.112.112.112"],
            icon: "shield.fill"
        ),
        DNSProfile(
            name: "OpenDNS",
            servers: ["208.67.222.222", "208.67.220.220"],
            icon: "lock.shield.fill"
        ),
        DNSProfile(
            name: "System Default",
            servers: [],
            icon: "gear"
        )
    ]
}

struct DNSLatencyResult: Identifiable {
    let id = UUID()
    let profile: DNSProfile
    var latency: Double? // milliseconds
    var isLoading: Bool = false
    var error: String?
    
    var latencyDisplay: String {
        if isLoading {
            return "Testing..."
        }
        if let error = error {
            return error
        }
        if let latency = latency {
            return String(format: "%.0fms", latency)
        }
        return "—"
    }
}
