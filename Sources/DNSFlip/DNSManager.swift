import Foundation
import SystemConfiguration

@MainActor
class DNSManager: ObservableObject {
    @Published var currentDNS: [String] = []
    @Published var activeInterface: String = "Wi-Fi"
    @Published var isLoading: Bool = false
    @Published var lastError: String?
    @Published var latencyResults: [DNSLatencyResult] = []
    
    private let userDefaults = UserDefaults.standard
    private let lastProfileKey = "lastSelectedProfile"
    
    init() {
        detectActiveInterface()
        refreshCurrentDNS()
    }
    
    // MARK: - Interface Detection
    
    func detectActiveInterface() {
        // Try common interface names
        let interfaces = ["Wi-Fi", "Ethernet", "USB 10/100/1000 LAN", "Thunderbolt Ethernet"]
        
        for interface in interfaces {
            let output = runCommand("/usr/sbin/networksetup", arguments: ["-getinfo", interface])
            if !output.contains("** Error") && output.contains("IP address") {
                activeInterface = interface
                return
            }
        }
        
        // Fallback to Wi-Fi
        activeInterface = "Wi-Fi"
    }
    
    // MARK: - DNS Reading
    
    func refreshCurrentDNS() {
        let output = runCommand("/usr/sbin/scutil", arguments: ["--dns"])
        currentDNS = parseDNSFromScutil(output)
        
        // Also try networksetup for more accurate per-interface info
        let networksetupOutput = runCommand("/usr/sbin/networksetup", arguments: ["-getdnsservers", activeInterface])
        if !networksetupOutput.contains("There aren't any DNS Servers") {
            let servers = networksetupOutput
                .components(separatedBy: .newlines)
                .map { $0.trimmingCharacters(in: .whitespaces) }
                .filter { isValidIP($0) }
            if !servers.isEmpty {
                currentDNS = servers
            }
        }
    }
    
    private func parseDNSFromScutil(_ output: String) -> [String] {
        var servers: [String] = []
        let lines = output.components(separatedBy: .newlines)
        
        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("nameserver") {
                let parts = trimmed.components(separatedBy: ":")
                if parts.count >= 2 {
                    let ip = parts[1].trimmingCharacters(in: .whitespaces)
                    if isValidIP(ip) && !servers.contains(ip) {
                        servers.append(ip)
                    }
                }
            }
        }
        
        return servers
    }
    
    private func isValidIP(_ string: String) -> Bool {
        let parts = string.components(separatedBy: ".")
        guard parts.count == 4 else { return false }
        return parts.allSatisfy { part in
            if let num = Int(part) {
                return num >= 0 && num <= 255
            }
            return false
        }
    }
    
    // MARK: - DNS Switching
    
    func switchToProfile(_ profile: DNSProfile) async {
        isLoading = true
        lastError = nil
        
        defer {
            isLoading = false
            refreshCurrentDNS()
        }
        
        let arguments: [String]
        if profile.servers.isEmpty {
            // Reset to DHCP
            arguments = ["-setdnsservers", activeInterface, "Empty"]
        } else {
            arguments = ["-setdnsservers", activeInterface] + profile.servers
        }
        
        let output = runCommand("/usr/sbin/networksetup", arguments: arguments)
        
        if output.contains("Error") || output.contains("error") {
            lastError = "Failed to change DNS. May require admin privileges."
        } else {
            // Save successful selection
            saveLastProfile(profile)
            
            // Flush DNS cache
            _ = runCommand("/usr/bin/dscacheutil", arguments: ["-flushcache"])
            _ = runCommand("/usr/bin/killall", arguments: ["-HUP", "mDNSResponder"])
        }
    }
    
    // MARK: - Speed Test
    
    func testAllLatencies() async {
        let profiles = DNSProfile.presets.filter { !$0.servers.isEmpty }
        
        latencyResults = profiles.map { DNSLatencyResult(profile: $0, isLoading: true) }
        
        await withTaskGroup(of: (UUID, Double?, String?).self) { group in
            for profile in profiles {
                group.addTask {
                    let result = await self.measureLatency(for: profile.servers.first!)
                    return (profile.id, result.0, result.1)
                }
            }
            
            for await (id, latency, error) in group {
                if let index = latencyResults.firstIndex(where: { $0.profile.id == id }) {
                    latencyResults[index].latency = latency
                    latencyResults[index].error = error
                    latencyResults[index].isLoading = false
                }
            }
        }
    }
    
    private func measureLatency(for server: String) async -> (Double?, String?) {
        let startTime = CFAbsoluteTimeGetCurrent()
        
        // Use dig for DNS query timing
        let output = runCommand("/usr/bin/dig", arguments: ["@\(server)", "google.com", "+time=2", "+tries=1"])
        
        let endTime = CFAbsoluteTimeGetCurrent()
        let elapsed = (endTime - startTime) * 1000 // Convert to ms
        
        if output.contains("connection timed out") || output.contains("no servers could be reached") {
            return (nil, "Timeout")
        }
        
        // Parse Query time from dig output
        if let range = output.range(of: "Query time: "),
           let endRange = output.range(of: " msec", range: range.upperBound..<output.endIndex) {
            let timeStr = String(output[range.upperBound..<endRange.lowerBound])
            if let time = Double(timeStr) {
                return (time, nil)
            }
        }
        
        // Fallback to measured time
        return (elapsed, nil)
    }
    
    // MARK: - Persistence
    
    func saveLastProfile(_ profile: DNSProfile) {
        if let encoded = try? JSONEncoder().encode(profile) {
            userDefaults.set(encoded, forKey: lastProfileKey)
        }
    }
    
    func loadLastProfile() -> DNSProfile? {
        guard let data = userDefaults.data(forKey: lastProfileKey),
              let profile = try? JSONDecoder().decode(DNSProfile.self, from: data) else {
            return nil
        }
        return profile
    }
    
    // MARK: - Custom Profiles
    
    private let customProfilesKey = "customProfiles"
    
    func saveCustomProfile(_ profile: DNSProfile) {
        var profiles = loadCustomProfiles()
        profiles.append(profile)
        if let encoded = try? JSONEncoder().encode(profiles) {
            userDefaults.set(encoded, forKey: customProfilesKey)
        }
    }
    
    func loadCustomProfiles() -> [DNSProfile] {
        guard let data = userDefaults.data(forKey: customProfilesKey),
              let profiles = try? JSONDecoder().decode([DNSProfile].self, from: data) else {
            return []
        }
        return profiles
    }
    
    func deleteCustomProfile(_ profile: DNSProfile) {
        var profiles = loadCustomProfiles()
        profiles.removeAll { $0.id == profile.id }
        if let encoded = try? JSONEncoder().encode(profiles) {
            userDefaults.set(encoded, forKey: customProfilesKey)
        }
    }
    
    // MARK: - Shell Commands
    
    private func runCommand(_ command: String, arguments: [String]) -> String {
        let process = Process()
        let pipe = Pipe()
        
        process.executableURL = URL(fileURLWithPath: command)
        process.arguments = arguments
        process.standardOutput = pipe
        process.standardError = pipe
        
        do {
            try process.run()
            process.waitUntilExit()
            
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            return String(data: data, encoding: .utf8) ?? ""
        } catch {
            return "Error: \(error.localizedDescription)"
        }
    }
    
    // MARK: - Display Helpers
    
    var currentDNSDisplay: String {
        if currentDNS.isEmpty {
            return "DHCP"
        }
        
        // Check if it matches a known profile
        for profile in DNSProfile.presets {
            if Set(profile.servers) == Set(currentDNS) {
                return profile.name
            }
        }
        
        // Return first IP
        return currentDNS.first ?? "Unknown"
    }
    
    var currentDNSMenuDisplay: String {
        let display = currentDNSDisplay
        if display.count > 12 {
            return String(display.prefix(10)) + "…"
        }
        return display
    }
}
