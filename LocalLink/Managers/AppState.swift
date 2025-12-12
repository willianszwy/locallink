import Foundation
import SwiftUI
import Combine

/// Estado global da aplicação
class AppState: ObservableObject {
    static let shared = AppState()
    
    // MARK: - Published State
    
    @Published var servers: [Server] = []
    @Published var tunnels: [Tunnel] = []
    @Published var localServices: [LocalService] = []
    
    // Window management
    @Published var showingServerForm: Bool = false
    @Published var showingTunnelForm: Bool = false
    @Published var showingPreferences: Bool = false
    @Published var editingServer: Server? = nil
    @Published var editingTunnel: Tunnel? = nil
    @Published var selectedServerForTunnel: Server? = nil
    @Published var prefilledLocalPort: Int? = nil
    
    // MARK: - Managers
    
    let tunnelManager = SSHTunnelManager.shared
    let portScanner = PortScanner()
    let persistence = PersistenceManager.shared
    
    private var cancellables = Set<AnyCancellable>()
    
    private init() {
        // Carrega dados salvos
        servers = persistence.loadServers()
        tunnels = persistence.loadTunnels()
        
        // Observa mudanças no port scanner
        portScanner.$localServices
            .receive(on: DispatchQueue.main)
            .sink { [weak self] services in
                self?.localServices = services
            }
            .store(in: &cancellables)
        
        // Inicia scan periódico
        portScanner.startPeriodicScan(intervalSeconds: persistence.scanIntervalSeconds)
        
        // Auto-conecta túneis marcados
        autoConnectTunnels()
    }
    
    // MARK: - Server Management
    
    func addServer(_ server: Server) {
        servers.append(server)
        saveServers()
    }
    
    func updateServer(_ server: Server) {
        if let index = servers.firstIndex(where: { $0.id == server.id }) {
            servers[index] = server
            saveServers()
        }
    }
    
    func deleteServer(_ server: Server) {
        // Remove túneis associados
        tunnels.removeAll { $0.serverId == server.id }
        saveTunnels()
        
        // Remove servidor
        servers.removeAll { $0.id == server.id }
        saveServers()
    }
    
    func server(for tunnel: Tunnel) -> Server? {
        servers.first { $0.id == tunnel.serverId }
    }
    
    private func saveServers() {
        persistence.saveServers(servers)
    }
    
    // MARK: - Tunnel Management
    
    func addTunnel(_ tunnel: Tunnel) {
        tunnels.append(tunnel)
        saveTunnels()
    }
    
    func updateTunnel(_ tunnel: Tunnel) {
        if let index = tunnels.firstIndex(where: { $0.id == tunnel.id }) {
            tunnels[index] = tunnel
            saveTunnels()
        }
    }
    
    func deleteTunnel(_ tunnel: Tunnel) {
        // Para o túnel se estiver ativo
        tunnelManager.stopTunnel(tunnel)
        
        tunnels.removeAll { $0.id == tunnel.id }
        saveTunnels()
    }
    
    func toggleTunnel(_ tunnel: Tunnel) {
        if tunnelManager.isTunnelActive(tunnel) {
            tunnelManager.stopTunnel(tunnel)
        } else {
            if let server = server(for: tunnel) {
                tunnelManager.startTunnel(tunnel, server: server)
            }
        }
    }
    
    func tunnelsForServer(_ server: Server) -> [Tunnel] {
        tunnels.filter { $0.serverId == server.id }
    }
    
    private func saveTunnels() {
        persistence.saveTunnels(tunnels)
    }
    
    // MARK: - Auto Connect
    
    private func autoConnectTunnels() {
        for tunnel in tunnels where tunnel.autoConnect {
            if let server = server(for: tunnel) {
                // Pequeno delay para não sobrecarregar
                DispatchQueue.main.asyncAfter(deadline: .now() + Double.random(in: 0.5...2.0)) {
                    self.tunnelManager.startTunnel(tunnel, server: server)
                }
            }
        }
    }
    
    // MARK: - Quick Actions
    
    /// Cria um túnel rápido a partir de um serviço detectado
    func createQuickTunnel(from service: LocalService, server: Server, remotePort: Int? = nil) {
        let tunnel = Tunnel(
            serverId: server.id,
            localPort: service.port,
            remotePort: remotePort ?? service.port,
            autoConnect: false
        )
        
        addTunnel(tunnel)
        tunnelManager.startTunnel(tunnel, server: server)
    }
    
    /// Abre o formulário de túnel com porta pré-preenchida
    func openTunnelForm(forLocalPort port: Int, server: Server? = nil) {
        prefilledLocalPort = port
        selectedServerForTunnel = server ?? servers.first
        editingTunnel = nil
        showingTunnelForm = true
    }
    
    // MARK: - Cleanup
    
    func shutdown() {
        portScanner.stopPeriodicScan()
        tunnelManager.stopAllTunnels()
    }
}
