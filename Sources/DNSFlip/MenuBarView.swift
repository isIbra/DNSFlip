import SwiftUI

struct MenuBarView: View {
    @ObservedObject var dnsManager: DNSManager
    @State private var showingAddCustom = false
    @State private var customName = ""
    @State private var customServers = ""
    @State private var showingSpeedTest = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            headerSection
            
            Divider()
                .padding(.vertical, 8)
            
            // Current Status
            statusSection
            
            Divider()
                .padding(.vertical, 8)
            
            // DNS Profiles
            profilesSection
            
            // Custom Profiles
            if !dnsManager.loadCustomProfiles().isEmpty {
                customProfilesSection
            }
            
            Divider()
                .padding(.vertical, 8)
            
            // Actions
            actionsSection
            
            Divider()
                .padding(.vertical, 8)
            
            // Footer
            footerSection
        }
        .padding(12)
        .frame(width: 280)
        .sheet(isPresented: $showingAddCustom) {
            addCustomSheet
        }
        .sheet(isPresented: $showingSpeedTest) {
            speedTestSheet
        }
    }
    
    // MARK: - Header
    
    private var headerSection: some View {
        HStack {
            Image(systemName: "network")
                .font(.title2)
                .foregroundColor(.accentColor)
            
            VStack(alignment: .leading, spacing: 2) {
                Text("DNSFlip")
                    .font(.headline)
                Text("Quick DNS Switcher")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
        }
    }
    
    // MARK: - Status
    
    private var statusSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("Current DNS:")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                Spacer()
                Button(action: { dnsManager.refreshCurrentDNS() }) {
                    Image(systemName: "arrow.clockwise")
                        .font(.caption)
                }
                .buttonStyle(.plain)
                .help("Refresh")
            }
            
            Text(dnsManager.currentDNS.isEmpty ? "System Default (DHCP)" : dnsManager.currentDNS.joined(separator: ", "))
                .font(.system(.body, design: .monospaced))
                .foregroundColor(.primary)
            
            Text("Interface: \(dnsManager.activeInterface)")
                .font(.caption)
                .foregroundColor(.secondary)
            
            if let error = dnsManager.lastError {
                Text(error)
                    .font(.caption)
                    .foregroundColor(.red)
            }
        }
    }
    
    // MARK: - Profiles
    
    private var profilesSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("DNS Profiles")
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            ForEach(DNSProfile.presets) { profile in
                ProfileButton(
                    profile: profile,
                    isActive: isProfileActive(profile),
                    isLoading: dnsManager.isLoading
                ) {
                    Task {
                        await dnsManager.switchToProfile(profile)
                    }
                }
            }
        }
    }
    
    private var customProfilesSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Custom")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .padding(.top, 8)
            
            ForEach(dnsManager.loadCustomProfiles()) { profile in
                HStack {
                    ProfileButton(
                        profile: profile,
                        isActive: isProfileActive(profile),
                        isLoading: dnsManager.isLoading
                    ) {
                        Task {
                            await dnsManager.switchToProfile(profile)
                        }
                    }
                    
                    Button(action: {
                        dnsManager.deleteCustomProfile(profile)
                    }) {
                        Image(systemName: "trash")
                            .font(.caption)
                            .foregroundColor(.red)
                    }
                    .buttonStyle(.plain)
                    .help("Delete")
                }
            }
        }
    }
    
    private func isProfileActive(_ profile: DNSProfile) -> Bool {
        if profile.servers.isEmpty {
            return dnsManager.currentDNS.isEmpty
        }
        return Set(profile.servers) == Set(dnsManager.currentDNS)
    }
    
    // MARK: - Actions
    
    private var actionsSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Button(action: { showingSpeedTest = true }) {
                HStack {
                    Image(systemName: "speedometer")
                    Text("Speed Test")
                }
            }
            .buttonStyle(.plain)
            
            Button(action: { showingAddCustom = true }) {
                HStack {
                    Image(systemName: "plus.circle")
                    Text("Add Custom DNS")
                }
            }
            .buttonStyle(.plain)
        }
    }
    
    // MARK: - Footer
    
    private var footerSection: some View {
        HStack {
            Button("Quit") {
                NSApplication.shared.terminate(nil)
            }
            .buttonStyle(.plain)
            .foregroundColor(.secondary)
            
            Spacer()
            
            Text("v1.0.0")
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
    
    // MARK: - Add Custom Sheet
    
    private var addCustomSheet: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Add Custom DNS")
                .font(.headline)
            
            TextField("Name (e.g., Work DNS)", text: $customName)
                .textFieldStyle(.roundedBorder)
            
            TextField("Servers (comma-separated)", text: $customServers)
                .textFieldStyle(.roundedBorder)
            
            Text("Example: 10.0.0.1, 10.0.0.2")
                .font(.caption)
                .foregroundColor(.secondary)
            
            HStack {
                Button("Cancel") {
                    showingAddCustom = false
                    customName = ""
                    customServers = ""
                }
                
                Spacer()
                
                Button("Save") {
                    let servers = customServers
                        .components(separatedBy: ",")
                        .map { $0.trimmingCharacters(in: .whitespaces) }
                        .filter { !$0.isEmpty }
                    
                    let profile = DNSProfile(
                        name: customName,
                        servers: servers,
                        isCustom: true,
                        icon: "star.fill"
                    )
                    dnsManager.saveCustomProfile(profile)
                    showingAddCustom = false
                    customName = ""
                    customServers = ""
                }
                .disabled(customName.isEmpty || customServers.isEmpty)
            }
        }
        .padding()
        .frame(width: 300)
    }
    
    // MARK: - Speed Test Sheet
    
    private var speedTestSheet: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("DNS Speed Test")
                    .font(.headline)
                
                Spacer()
                
                Button(action: {
                    Task {
                        await dnsManager.testAllLatencies()
                    }
                }) {
                    Image(systemName: "arrow.clockwise")
                }
                .disabled(dnsManager.latencyResults.contains { $0.isLoading })
            }
            
            if dnsManager.latencyResults.isEmpty {
                Text("Click refresh to test DNS latencies")
                    .foregroundColor(.secondary)
            } else {
                ForEach(dnsManager.latencyResults.sorted { ($0.latency ?? 9999) < ($1.latency ?? 9999) }) { result in
                    HStack {
                        Image(systemName: result.profile.icon)
                            .frame(width: 20)
                        
                        Text(result.profile.name)
                        
                        Spacer()
                        
                        if result.isLoading {
                            ProgressView()
                                .scaleEffect(0.6)
                        } else {
                            Text(result.latencyDisplay)
                                .font(.system(.body, design: .monospaced))
                                .foregroundColor(latencyColor(result.latency))
                        }
                    }
                }
            }
            
            HStack {
                Spacer()
                Button("Close") {
                    showingSpeedTest = false
                }
            }
        }
        .padding()
        .frame(width: 300)
        .onAppear {
            if dnsManager.latencyResults.isEmpty {
                Task {
                    await dnsManager.testAllLatencies()
                }
            }
        }
    }
    
    private func latencyColor(_ latency: Double?) -> Color {
        guard let latency = latency else { return .secondary }
        if latency < 20 { return .green }
        if latency < 50 { return .yellow }
        return .orange
    }
}

// MARK: - Profile Button

struct ProfileButton: View {
    let profile: DNSProfile
    let isActive: Bool
    let isLoading: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack {
                Image(systemName: profile.icon)
                    .frame(width: 20)
                    .foregroundColor(isActive ? .accentColor : .secondary)
                
                VStack(alignment: .leading, spacing: 1) {
                    Text(profile.name)
                        .foregroundColor(.primary)
                    
                    if !profile.servers.isEmpty {
                        Text(profile.serversString)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                Spacer()
                
                if isActive {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.accentColor)
                }
            }
            .padding(.vertical, 4)
            .padding(.horizontal, 8)
            .background(isActive ? Color.accentColor.opacity(0.1) : Color.clear)
            .cornerRadius(6)
        }
        .buttonStyle(.plain)
        .disabled(isLoading)
    }
}

#Preview {
    MenuBarView(dnsManager: DNSManager())
}
