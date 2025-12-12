import Foundation

/// Representa um túnel SSH Remote Forward
struct Tunnel: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var serverId: UUID         // ID do servidor relacionado
    var localPort: Int         // Porta local (seu Mac): 3000
    var remotePort: Int        // Porta no servidor remoto: 80
    var isActive: Bool = false // Túnel está ativo?
    var autoConnect: Bool = false // Conectar automaticamente ao iniciar?
    
    /// Descrição curta do túnel
    var shortDescription: String {
        ":\(localPort) → :\(remotePort)"
    }
    
    /// Descrição completa para logs
    var fullDescription: String {
        "localhost:\(localPort) → remote:\(remotePort)"
    }
    
    /// Argumento -R para o comando SSH
    var remoteForwardArgument: String {
        "\(remotePort):localhost:\(localPort)"
    }
}

// MARK: - Preview/Test Data
extension Tunnel {
    static let example = Tunnel(
        serverId: UUID(),
        localPort: 3000,
        remotePort: 80,
        autoConnect: true
    )
}
