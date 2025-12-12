import SwiftUI

/// Formulário para adicionar/editar servidor SSH
struct ServerFormView: View {
    @ObservedObject var appState: AppState
    var onClose: () -> Void
    
    // Form state
    @State private var name: String = ""
    @State private var host: String = ""
    @State private var port: String = "22"
    @State private var username: String = ""
    @State private var identityFile: String = "~/.ssh/id_rsa"
    
    // Testing state
    @State private var isTesting: Bool = false
    @State private var testResult: TestResult? = nil
    
    enum TestResult {
        case success
        case failure(String)
    }
    
    var isEditing: Bool {
        appState.editingServer != nil
    }
    
    var isValid: Bool {
        !name.isEmpty && !host.isEmpty && !username.isEmpty && !identityFile.isEmpty
    }
    
    var body: some View {
        VStack(spacing: 16) {
            // Header
            HStack {
                Text(isEditing ? "Editar Servidor" : "Novo Servidor")
                    .font(.headline)
                Spacer()
                Button(action: { onClose() }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
            }
            
            // Form fields
            VStack(alignment: .leading, spacing: 12) {
                FormField(label: "Nome", placeholder: "Servidor Produção", text: $name)
                FormField(label: "Host", placeholder: "meuserver.com", text: $host)
                FormField(label: "Porta SSH", placeholder: "22", text: $port)
                    .onChange(of: port) { newValue in
                        port = newValue.filter { $0.isNumber }
                    }
                FormField(label: "Usuário", placeholder: "deploy", text: $username)
                
                // Identity file with file picker
                VStack(alignment: .leading, spacing: 4) {
                    Text("Chave SSH")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    HStack {
                        TextField("~/.ssh/id_rsa", text: $identityFile)
                            .textFieldStyle(.roundedBorder)
                        
                        Button(action: selectIdentityFile) {
                            Image(systemName: "folder")
                        }
                        .buttonStyle(.bordered)
                    }
                }
            }
            
            // Test connection button
            HStack {
                Button(action: testConnection) {
                    if isTesting {
                        ProgressView()
                            .scaleEffect(0.8)
                    } else {
                        Label("Testar Conexão", systemImage: "antenna.radiowaves.left.and.right")
                    }
                }
                .disabled(!isValid || isTesting)
                
                if let result = testResult {
                    switch result {
                    case .success:
                        Label("Sucesso!", systemImage: "checkmark.circle.fill")
                            .foregroundColor(.green)
                    case .failure(let message):
                        Label(message, systemImage: "xmark.circle.fill")
                            .foregroundColor(.red)
                            .lineLimit(1)
                    }
                }
                
                Spacer()
            }
            
            Divider()
            
            // Action buttons
            HStack {
                Button("Cancelar") {
                    onClose()
                }
                .keyboardShortcut(.escape)
                
                Spacer()
                
                Button(isEditing ? "Salvar" : "Adicionar") {
                    saveServer()
                    onClose()
                }
                .keyboardShortcut(.return)
                .disabled(!isValid)
                .buttonStyle(.borderedProminent)
            }
        }
        .padding(20)
        .frame(width: 400)
        .onAppear {
            if let server = appState.editingServer {
                name = server.name
                host = server.host
                port = "\(server.port)"
                username = server.username
                identityFile = server.identityFile
            }
        }
        .onDisappear {
            appState.editingServer = nil
        }
    }
    
    // MARK: - Actions
    
    private func selectIdentityFile() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.directoryURL = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".ssh")
        panel.showsHiddenFiles = true
        
        if panel.runModal() == .OK, let url = panel.url {
            // Convert to ~ notation if in home directory
            let homePath = FileManager.default.homeDirectoryForCurrentUser.path
            if url.path.hasPrefix(homePath) {
                identityFile = url.path.replacingOccurrences(of: homePath, with: "~")
            } else {
                identityFile = url.path
            }
        }
    }
    
    private func testConnection() {
        isTesting = true
        testResult = nil
        
        let server = buildServer()
        
        DispatchQueue.global(qos: .userInitiated).async {
            let result = performSSHTest(server: server)
            
            DispatchQueue.main.async {
                isTesting = false
                testResult = result
            }
        }
    }
    
    private func performSSHTest(server: Server) -> TestResult {
        let process = Process()
        let pipe = Pipe()
        
        process.executableURL = URL(fileURLWithPath: "/usr/bin/ssh")
        process.arguments = [
            "-o", "BatchMode=yes",
            "-o", "ConnectTimeout=5",
            "-o", "StrictHostKeyChecking=accept-new",
            "-i", server.expandedIdentityFile,
            "-p", "\(server.port)",
            server.connectionString,
            "echo", "OK"
        ]
        process.standardOutput = pipe
        process.standardError = pipe
        
        do {
            try process.run()
            process.waitUntilExit()
            
            if process.terminationStatus == 0 {
                return .success
            } else {
                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                let output = String(data: data, encoding: .utf8) ?? "Erro desconhecido"
                return .failure(output.trimmingCharacters(in: .whitespacesAndNewlines).components(separatedBy: "\n").first ?? "Falha na conexão")
            }
        } catch {
            return .failure(error.localizedDescription)
        }
    }
    
    private func buildServer() -> Server {
        Server(
            id: appState.editingServer?.id ?? UUID(),
            name: name,
            host: host,
            port: Int(port) ?? 22,
            username: username,
            identityFile: identityFile
        )
    }
    
    private func saveServer() {
        let server = buildServer()
        
        if isEditing {
            appState.updateServer(server)
        } else {
            appState.addServer(server)
        }
    }
}

// MARK: - Form Field Helper

struct FormField: View {
    let label: String
    let placeholder: String
    @Binding var text: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
            
            TextField(placeholder, text: $text)
                .textFieldStyle(.roundedBorder)
        }
    }
}

// MARK: - Preview

struct ServerFormView_Previews: PreviewProvider {
    static var previews: some View {
        ServerFormView(appState: AppState.shared) {}
    }
}
