import Foundation
import Combine

/// Escaneia portas locais para detectar serviços em execução
class PortScanner: ObservableObject {
    @Published var localServices: [LocalService] = []
    @Published var isScanning: Bool = false
    
    private var scanTimer: Timer?
    
    /// Portas comuns de desenvolvimento para destacar
    private let commonDevPorts: Set<Int> = [
        3000, 3001, 3002,  // React, Next.js, Express
        4200,              // Angular
        5000, 5001,        // Flask, .NET
        5173, 5174,        // Vite
        8000, 8001,        // Django, uvicorn
        8080, 8081,        // Java, Spring, Tomcat
        8888,              // Jupyter
        9000,              // PHP
    ]
    
    /// Inicia o scan periódico
    func startPeriodicScan(intervalSeconds: Int = 5) {
        stopPeriodicScan()
        
        // Scan inicial
        scan()
        
        // Timer para scans periódicos
        scanTimer = Timer.scheduledTimer(withTimeInterval: TimeInterval(intervalSeconds), repeats: true) { [weak self] _ in
            self?.scan()
        }
    }
    
    /// Para o scan periódico
    func stopPeriodicScan() {
        scanTimer?.invalidate()
        scanTimer = nil
    }
    
    /// Executa um scan único
    func scan() {
        isScanning = true
        
        DispatchQueue.global(qos: .background).async { [weak self] in
            guard let self = self else { return }
            
            let services = self.detectListeningPorts()
            
            DispatchQueue.main.async {
                self.localServices = services
                self.isScanning = false
            }
        }
    }
    
    /// Detecta portas em listening usando lsof
    private func detectListeningPorts() -> [LocalService] {
        let process = Process()
        let pipe = Pipe()
        
        process.executableURL = URL(fileURLWithPath: "/usr/sbin/lsof")
        process.arguments = ["-iTCP", "-sTCP:LISTEN", "-n", "-P"]
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        
        do {
            try process.run()
            process.waitUntilExit()
            
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            guard let output = String(data: data, encoding: .utf8) else {
                return []
            }
            
            return parseLsofOutput(output)
        } catch {
            print("❌ Failed to run lsof: \(error)")
            return []
        }
    }
    
    /// Parseia o output do lsof
    private func parseLsofOutput(_ output: String) -> [LocalService] {
        var services: [LocalService] = []
        var seenPorts: Set<Int> = []
        
        let lines = output.components(separatedBy: "\n")
        
        // Regex para extrair porta do campo NAME
        // Formato: *:3000 ou 127.0.0.1:3000 ou [::1]:3000
        let portRegex = try? NSRegularExpression(pattern: ":([0-9]+)\\s*\\(LISTEN\\)|:([0-9]+)$", options: [])
        
        for line in lines {
            let components = line.split(separator: " ", omittingEmptySubsequences: true)
            
            // Precisa ter pelo menos COMMAND, PID, USER
            guard components.count >= 9 else { continue }
            
            let processName = String(components[0])
            let pidString = String(components[1])
            let nameField = String(components.last ?? "")
            
            guard let pid = Int(pidString) else { continue }
            
            // Extrai a porta do campo NAME
            if let match = portRegex?.firstMatch(in: nameField, options: [], range: NSRange(nameField.startIndex..., in: nameField)) {
                var portString: String?
                
                // Tenta o primeiro grupo de captura
                if let range = Range(match.range(at: 1), in: nameField), !nameField[range].isEmpty {
                    portString = String(nameField[range])
                }
                // Tenta o segundo grupo de captura
                else if let range = Range(match.range(at: 2), in: nameField), !nameField[range].isEmpty {
                    portString = String(nameField[range])
                }
                
                if let portStr = portString, let port = Int(portStr) {
                    // Evita duplicatas e ignora portas do sistema
                    if !seenPorts.contains(port) && port >= 1024 {
                        seenPorts.insert(port)
                        
                        let service = LocalService(
                            processName: processName,
                            port: port,
                            pid: pid
                        )
                        services.append(service)
                    }
                }
            }
        }
        
        // Ordena por porta, priorizando portas comuns de dev
        return services.sorted { service1, service2 in
            let isCommon1 = commonDevPorts.contains(service1.port)
            let isCommon2 = commonDevPorts.contains(service2.port)
            
            if isCommon1 && !isCommon2 { return true }
            if !isCommon1 && isCommon2 { return false }
            return service1.port < service2.port
        }
    }
    
    deinit {
        stopPeriodicScan()
    }
}
