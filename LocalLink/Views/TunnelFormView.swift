import SwiftUI

/// Formulário para criar/editar túneis SSH
struct TunnelFormView: View {
    @ObservedObject var appState: AppState
    var onClose: () -> Void
    
    // Form state
    @State private var selectedServerId: UUID? = nil
    @State private var localPort: String = ""
    @State private var remotePort: String = ""
    @State private var autoConnect: Bool = false
    @State private var sameAsLocal: Bool = true
    
    var isEditing: Bool {
        appState.editingTunnel != nil
    }
    
    var isValid: Bool {
        selectedServerId != nil &&
        !localPort.isEmpty &&
        Int(localPort) != nil &&
        !remotePort.isEmpty &&
        Int(remotePort) != nil
    }
    
    var selectedServer: Server? {
        guard let id = selectedServerId else { return nil }
        return appState.servers.first { $0.id == id }
    }
    
    var body: some View {
        VStack(spacing: 16) {
            // Header
            HStack {
                Text(isEditing ? "Editar Túnel" : "Novo Túnel")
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
                // Server picker
                VStack(alignment: .leading, spacing: 4) {
                    Text("Servidor")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Picker("", selection: $selectedServerId) {
                        Text("Selecione um servidor")
                            .tag(nil as UUID?)
                        
                        ForEach(appState.servers) { server in
                            Text("\(server.name) (\(server.host))")
                                .tag(server.id as UUID?)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                }
                
                // Ports section
                VStack(alignment: .leading, spacing: 8) {
                    // Local port
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Porta Local (seu Mac)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        HStack {
                            TextField("3000", text: $localPort)
                                .textFieldStyle(.roundedBorder)
                                .frame(width: 100)
                                .onChange(of: localPort) { newValue in
                                    localPort = newValue.filter { $0.isNumber }
                                    if sameAsLocal {
                                        remotePort = localPort
                                    }
                                }
                            
                            // Quick pick from detected services
                            if !appState.localServices.isEmpty {
                                Menu {
                                    ForEach(appState.localServices) { service in
                                        Button("\(service.icon) \(service.processName) (:\(service.port))") {
                                            localPort = "\(service.port)"
                                            if sameAsLocal {
                                                remotePort = localPort
                                            }
                                        }
                                    }
                                } label: {
                                    Text("Detectados ▾")
                                        .font(.caption)
                                }
                                .menuStyle(.borderlessButton)
                            }
                        }
                    }
                    
                    // Same as local toggle
                    Toggle("Usar mesma porta no servidor", isOn: $sameAsLocal)
                        .font(.caption)
                        .onChange(of: sameAsLocal) { newValue in
                            if newValue {
                                remotePort = localPort
                            }
                        }
                    
                    // Remote port
                    if !sameAsLocal {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Porta Remota (no servidor)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            
                            TextField("80", text: $remotePort)
                                .textFieldStyle(.roundedBorder)
                                .frame(width: 100)
                                .onChange(of: remotePort) { newValue in
                                    remotePort = newValue.filter { $0.isNumber }
                                }
                        }
                    }
                }
                
                // Visual representation
                if let server = selectedServer, !localPort.isEmpty, !remotePort.isEmpty {
                    tunnelVisual(server: server)
                }
                
                // Auto connect
                Toggle("Conectar automaticamente ao iniciar", isOn: $autoConnect)
                    .font(.system(size: 13))
            }
            
            Divider()
            
            // Action buttons
            HStack {
                Button("Cancelar") {
                    onClose()
                }
                .keyboardShortcut(.escape)
                
                Spacer()
                
                Button(isEditing ? "Salvar" : "Criar Túnel") {
                    saveTunnel()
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
            // Pre-fill from editing tunnel
            if let tunnel = appState.editingTunnel {
                selectedServerId = tunnel.serverId
                localPort = "\(tunnel.localPort)"
                remotePort = "\(tunnel.remotePort)"
                autoConnect = tunnel.autoConnect
                sameAsLocal = tunnel.localPort == tunnel.remotePort
            }
            // Pre-fill from selected server
            else if let server = appState.selectedServerForTunnel {
                selectedServerId = server.id
            }
            // Pre-fill local port from detected service
            if let port = appState.prefilledLocalPort {
                localPort = "\(port)"
                if sameAsLocal {
                    remotePort = "\(port)"
                }
            }
        }
        .onDisappear {
            // Clean up
            appState.prefilledLocalPort = nil
            appState.selectedServerForTunnel = nil
            appState.editingTunnel = nil
        }
    }
    
    // MARK: - Visual Components
    
    private func tunnelVisual(server: Server) -> some View {
        HStack {
            VStack {
                Image(systemName: "laptopcomputer")
                    .font(.title2)
                Text("Seu Mac")
                    .font(.caption)
                Text(":\(localPort)")
                    .font(.caption)
                    .foregroundColor(.blue)
            }
            
            Image(systemName: "arrow.right")
                .font(.title3)
                .foregroundColor(.green)
            
            VStack {
                Image(systemName: "server.rack")
                    .font(.title2)
                Text(server.name)
                    .font(.caption)
                Text(":\(remotePort)")
                    .font(.caption)
                    .foregroundColor(.orange)
            }
            
            Image(systemName: "arrow.right")
                .font(.title3)
                .foregroundColor(.green)
            
            VStack {
                Image(systemName: "globe")
                    .font(.title2)
                Text("Internet")
                    .font(.caption)
            }
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(Color.primary.opacity(0.05))
        .cornerRadius(8)
    }
    
    // MARK: - Actions
    
    private func saveTunnel() {
        guard let serverId = selectedServerId,
              let local = Int(localPort),
              let remote = Int(remotePort) else { return }
        
        let tunnel = Tunnel(
            id: appState.editingTunnel?.id ?? UUID(),
            serverId: serverId,
            localPort: local,
            remotePort: remote,
            isActive: false,
            autoConnect: autoConnect
        )
        
        if isEditing {
            appState.updateTunnel(tunnel)
        } else {
            appState.addTunnel(tunnel)
            
            // Start tunnel immediately
            if let server = selectedServer {
                appState.tunnelManager.startTunnel(tunnel, server: server)
            }
        }
    }
}

// MARK: - Preview

struct TunnelFormView_Previews: PreviewProvider {
    static var previews: some View {
        TunnelFormView(appState: AppState.shared) {}
    }
}
