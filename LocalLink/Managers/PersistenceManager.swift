import Foundation

/// Gerencia a persistência de dados em arquivos JSON
class PersistenceManager {
    static let shared = PersistenceManager()
    
    private let fileManager = FileManager.default
    private let configDirectory: URL
    
    private var serversFileURL: URL {
        configDirectory.appendingPathComponent("servers.json")
    }
    
    private var tunnelsFileURL: URL {
        configDirectory.appendingPathComponent("tunnels.json")
    }
    
    private init() {
        // Cria diretório ~/.locallink se não existir
        configDirectory = fileManager.homeDirectoryForCurrentUser
            .appendingPathComponent(".locallink")
        
        if !fileManager.fileExists(atPath: configDirectory.path) {
            try? fileManager.createDirectory(at: configDirectory, withIntermediateDirectories: true)
        }
    }
    
    // MARK: - Servers
    
    func saveServers(_ servers: [Server]) {
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = .prettyPrinted
            let data = try encoder.encode(servers)
            try data.write(to: serversFileURL)
            print("✅ Servers saved to \(serversFileURL.path)")
        } catch {
            print("❌ Failed to save servers: \(error)")
        }
    }
    
    func loadServers() -> [Server] {
        guard fileManager.fileExists(atPath: serversFileURL.path) else {
            return []
        }
        
        do {
            let data = try Data(contentsOf: serversFileURL)
            let servers = try JSONDecoder().decode([Server].self, from: data)
            print("✅ Loaded \(servers.count) servers")
            return servers
        } catch {
            print("❌ Failed to load servers: \(error)")
            return []
        }
    }
    
    // MARK: - Tunnels
    
    func saveTunnels(_ tunnels: [Tunnel]) {
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = .prettyPrinted
            let data = try encoder.encode(tunnels)
            try data.write(to: tunnelsFileURL)
            print("✅ Tunnels saved to \(tunnelsFileURL.path)")
        } catch {
            print("❌ Failed to save tunnels: \(error)")
        }
    }
    
    func loadTunnels() -> [Tunnel] {
        guard fileManager.fileExists(atPath: tunnelsFileURL.path) else {
            return []
        }
        
        do {
            let data = try Data(contentsOf: tunnelsFileURL)
            let tunnels = try JSONDecoder().decode([Tunnel].self, from: data)
            print("✅ Loaded \(tunnels.count) tunnels")
            return tunnels
        } catch {
            print("❌ Failed to load tunnels: \(error)")
            return []
        }
    }
    
    // MARK: - Preferences
    
    var launchAtLogin: Bool {
        get { UserDefaults.standard.bool(forKey: "launchAtLogin") }
        set { UserDefaults.standard.set(newValue, forKey: "launchAtLogin") }
    }
    
    var showNotifications: Bool {
        get { UserDefaults.standard.object(forKey: "showNotifications") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "showNotifications") }
    }
    
    var autoReconnect: Bool {
        get { UserDefaults.standard.object(forKey: "autoReconnect") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "autoReconnect") }
    }
    
    var scanIntervalSeconds: Int {
        get { UserDefaults.standard.object(forKey: "scanIntervalSeconds") as? Int ?? 5 }
        set { UserDefaults.standard.set(newValue, forKey: "scanIntervalSeconds") }
    }
}
