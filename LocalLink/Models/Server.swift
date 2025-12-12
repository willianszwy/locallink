import Foundation

/// Representa um servidor SSH cadastrado
struct Server: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var name: String           // Nome amigável: "Servidor Produção"
    var host: String           // Host: "meuserver.com"
    var port: Int = 22         // Porta SSH (padrão: 22)
    var username: String       // Usuário SSH: "deploy"
    var identityFile: String   // Caminho da chave: "~/.ssh/id_rsa"
    
    /// Expande o caminho ~ para o path completo
    var expandedIdentityFile: String {
        if identityFile.hasPrefix("~") {
            return identityFile.replacingOccurrences(
                of: "~",
                with: FileManager.default.homeDirectoryForCurrentUser.path
            )
        }
        return identityFile
    }
    
    /// String de conexão SSH
    var connectionString: String {
        "\(username)@\(host)"
    }
}

// MARK: - Preview/Test Data
extension Server {
    static let example = Server(
        name: "Servidor Produção",
        host: "meuserver.com",
        port: 22,
        username: "deploy",
        identityFile: "~/.ssh/id_rsa"
    )
}
