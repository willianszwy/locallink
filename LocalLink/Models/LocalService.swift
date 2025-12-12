import Foundation

/// Representa um serviço local detectado (porta em uso)
struct LocalService: Identifiable, Hashable {
    var id: UUID = UUID()
    var processName: String    // Nome do processo: "node", "python"
    var port: Int              // Porta em uso: 3000
    var pid: Int               // Process ID: 12345
    
    /// Ícone baseado no tipo de processo
    var icon: String {
        switch processName.lowercased() {
        case "node", "npm":
            return "📦"
        case "python", "python3":
            return "🐍"
        case "ruby":
            return "💎"
        case "java":
            return "☕"
        case "php":
            return "🐘"
        case "go":
            return "🐹"
        case "postgres", "postgresql":
            return "🐘"
        case "mysql", "mysqld":
            return "🐬"
        case "redis-server":
            return "🔴"
        case "mongod":
            return "🍃"
        case "nginx":
            return "🌐"
        case "apache", "httpd":
            return "🪶"
        default:
            return "⚡"
        }
    }
    
    /// Descrição amigável
    var displayName: String {
        "\(icon) \(processName) (:\(port))"
    }
    
    /// Descrição do tipo de serviço baseado na porta
    var serviceHint: String {
        switch port {
        case 3000:
            return "React/Next.js/Express"
        case 3001:
            return "React Dev"
        case 4200:
            return "Angular"
        case 5000:
            return "Flask"
        case 5173:
            return "Vite"
        case 8000:
            return "Django/uvicorn"
        case 8080:
            return "Java/Spring"
        case 8888:
            return "Jupyter"
        case 5432:
            return "PostgreSQL"
        case 3306:
            return "MySQL"
        case 6379:
            return "Redis"
        case 27017:
            return "MongoDB"
        default:
            return ""
        }
    }
}

// MARK: - Preview/Test Data
extension LocalService {
    static let examples: [LocalService] = [
        LocalService(processName: "node", port: 3000, pid: 1234),
        LocalService(processName: "python", port: 5000, pid: 5678),
        LocalService(processName: "java", port: 8080, pid: 9012)
    ]
}
