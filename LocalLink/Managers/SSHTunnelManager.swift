import Foundation
import Combine
import AppKit

/// Status de um túnel
enum TunnelStatus: Equatable {
    case disconnected
    case connecting
    case connected
    case error(String)
    
    var icon: String {
        switch self {
        case .disconnected: return "🔴"
        case .connecting: return "🟡"
        case .connected: return "🟢"
        case .error: return "⚠️"
        }
    }
    
    var description: String {
        switch self {
        case .disconnected: return "Desconectado"
        case .connecting: return "Conectando..."
        case .connected: return "Conectado"
        case .error(let msg): return "Erro: \(msg)"
        }
    }
}

/// Gerencia os processos SSH para túneis Remote Forward
class SSHTunnelManager: ObservableObject {
    static let shared = SSHTunnelManager()
    
    /// Processos SSH ativos por tunnel ID
    @Published var activeProcesses: [UUID: Process] = [:]
    
    /// Status de cada túnel
    @Published var tunnelStatuses: [UUID: TunnelStatus] = [:]
    
    /// Output de erro por túnel (para debug)
    @Published var tunnelErrors: [UUID: String] = [:]
    
    private var outputPipes: [UUID: Pipe] = [:]
    private var errorPipes: [UUID: Pipe] = [:]
    
    private init() {}
    
    // MARK: - Public Methods
    
    /// Inicia um túnel SSH Remote Forward
    func startTunnel(_ tunnel: Tunnel, server: Server, completion: ((Bool, String?) -> Void)? = nil) {
        // Já está rodando?
        if activeProcesses[tunnel.id] != nil {
            completion?(true, nil)
            return
        }
        
        tunnelStatuses[tunnel.id] = .connecting
        
        let process = Process()
        let errorPipe = Pipe()
        
        process.executableURL = URL(fileURLWithPath: "/usr/bin/ssh")
        process.arguments = buildSSHArguments(tunnel: tunnel, server: server)
        process.standardOutput = FileHandle.nullDevice
        process.standardError = errorPipe
        
        errorPipes[tunnel.id] = errorPipe
        
        // Handler para quando o processo termina
        process.terminationHandler = { [weak self] proc in
            DispatchQueue.main.async {
                self?.handleProcessTermination(tunnel: tunnel, exitCode: proc.terminationStatus)
            }
        }
        
        // Lê erros em background
        errorPipe.fileHandleForReading.readabilityHandler = { [weak self] handle in
            let data = handle.availableData
            if !data.isEmpty, let errorString = String(data: data, encoding: .utf8) {
                DispatchQueue.main.async {
                    self?.tunnelErrors[tunnel.id] = errorString.trimmingCharacters(in: .whitespacesAndNewlines)
                }
            }
        }
        
        do {
            try process.run()
            activeProcesses[tunnel.id] = process
            
            // Aguarda um pouco para verificar se conectou
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { [weak self] in
                guard let self = self else { return }
                
                if process.isRunning {
                    self.tunnelStatuses[tunnel.id] = .connected
                    self.sendNotification(
                        title: "Túnel Ativo",
                        message: "\(tunnel.shortDescription) conectado a \(server.name)"
                    )
                    completion?(true, nil)
                } else {
                    let error = self.tunnelErrors[tunnel.id] ?? "Falha desconhecida"
                    self.tunnelStatuses[tunnel.id] = .error(error)
                    completion?(false, error)
                }
            }
            
            print("✅ Started SSH tunnel: \(tunnel.fullDescription)")
            
        } catch {
            tunnelStatuses[tunnel.id] = .error(error.localizedDescription)
            completion?(false, error.localizedDescription)
            print("❌ Failed to start tunnel: \(error)")
        }
    }
    
    /// Para um túnel específico
    func stopTunnel(_ tunnel: Tunnel) {
        stopTunnel(id: tunnel.id)
    }
    
    /// Para um túnel pelo ID
    func stopTunnel(id: UUID) {
        guard let process = activeProcesses[id] else { return }
        
        // Limpa handlers antes de terminar
        errorPipes[id]?.fileHandleForReading.readabilityHandler = nil
        
        if process.isRunning {
            process.terminate()
        }
        
        activeProcesses.removeValue(forKey: id)
        tunnelStatuses[id] = .disconnected
        tunnelErrors.removeValue(forKey: id)
        outputPipes.removeValue(forKey: id)
        errorPipes.removeValue(forKey: id)
        
        print("🛑 Stopped tunnel: \(id)")
    }
    
    /// Para todos os túneis
    func stopAllTunnels() {
        for id in activeProcesses.keys {
            stopTunnel(id: id)
        }
    }
    
    /// Verifica se um túnel está ativo
    func isTunnelActive(_ tunnel: Tunnel) -> Bool {
        guard let process = activeProcesses[tunnel.id] else { return false }
        return process.isRunning
    }
    
    /// Retorna o status de um túnel
    func status(for tunnel: Tunnel) -> TunnelStatus {
        tunnelStatuses[tunnel.id] ?? .disconnected
    }
    
    // MARK: - Private Methods
    
    private func buildSSHArguments(tunnel: Tunnel, server: Server) -> [String] {
        var args: [String] = []
        
        // Não executar comando remoto, apenas túnel
        args.append("-N")
        
        // Não pedir confirmação de known_hosts para novos hosts
        args.append(contentsOf: ["-o", "StrictHostKeyChecking=accept-new"])
        
        // Falha se não conseguir fazer o bind da porta remota
        args.append(contentsOf: ["-o", "ExitOnForwardFailure=yes"])
        
        // Keep-alive para detectar conexões mortas
        args.append(contentsOf: ["-o", "ServerAliveInterval=30"])
        args.append(contentsOf: ["-o", "ServerAliveCountMax=3"])
        
        // Chave SSH
        args.append(contentsOf: ["-i", server.expandedIdentityFile])
        
        // Porta SSH (se diferente de 22)
        if server.port != 22 {
            args.append(contentsOf: ["-p", "\(server.port)"])
        }
        
        // Remote Forward: -R remotePort:localhost:localPort
        args.append(contentsOf: ["-R", tunnel.remoteForwardArgument])
        
        // Conexão: user@host
        args.append(server.connectionString)
        
        print("🔧 SSH args: \(args.joined(separator: " "))")
        return args
    }
    
    private func handleProcessTermination(tunnel: Tunnel, exitCode: Int32) {
        activeProcesses.removeValue(forKey: tunnel.id)
        
        // Limpa handlers
        errorPipes[tunnel.id]?.fileHandleForReading.readabilityHandler = nil
        
        if exitCode == 0 {
            tunnelStatuses[tunnel.id] = .disconnected
        } else {
            let error = tunnelErrors[tunnel.id] ?? "Exit code: \(exitCode)"
            tunnelStatuses[tunnel.id] = .error(error)
            
            sendNotification(
                title: "Túnel Desconectado",
                message: ":\(tunnel.localPort) → :\(tunnel.remotePort) - \(error)"
            )
        }
        
        outputPipes.removeValue(forKey: tunnel.id)
        errorPipes.removeValue(forKey: tunnel.id)
        
        print("⚠️ Tunnel terminated with exit code: \(exitCode)")
    }
    
    private func sendNotification(title: String, message: String) {
        guard PersistenceManager.shared.showNotifications else { return }
        
        let notification = NSUserNotification()
        notification.title = title
        notification.informativeText = message
        notification.soundName = NSUserNotificationDefaultSoundName
        
        NSUserNotificationCenter.default.deliver(notification)
    }
    
    deinit {
        stopAllTunnels()
    }
}
