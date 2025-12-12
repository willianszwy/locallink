import SwiftUI
import ServiceManagement

/// View de preferências do app
struct PreferencesView: View {
    @ObservedObject var appState: AppState
    var onClose: (() -> Void)?
    
    @State private var launchAtLogin: Bool = PersistenceManager.shared.launchAtLogin
    @State private var showNotifications: Bool = PersistenceManager.shared.showNotifications
    @State private var autoReconnect: Bool = PersistenceManager.shared.autoReconnect
    @State private var scanInterval: Int = PersistenceManager.shared.scanIntervalSeconds
    
    let scanIntervalOptions = [3, 5, 10, 15, 30, 60]
    
    var body: some View {
        VStack(spacing: 16) {
            // Header
            HStack {
                Text("Preferências")
                    .font(.headline)
                Spacer()
                if let onClose = onClose {
                    Button(action: { onClose() }) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            
            // Settings
            VStack(alignment: .leading, spacing: 12) {
                // Launch at login
                Toggle(isOn: $launchAtLogin) {
                    VStack(alignment: .leading) {
                        Text("Iniciar com o macOS")
                        Text("O LocalLink abrirá automaticamente ao fazer login")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                .onChange(of: launchAtLogin) { newValue in
                    setLaunchAtLogin(newValue)
                }
                
                Divider()
                
                // Notifications
                Toggle(isOn: $showNotifications) {
                    VStack(alignment: .leading) {
                        Text("Mostrar notificações")
                        Text("Notifica quando túneis conectam ou desconectam")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                .onChange(of: showNotifications) { newValue in
                    PersistenceManager.shared.showNotifications = newValue
                }
                
                Divider()
                
                // Auto reconnect
                Toggle(isOn: $autoReconnect) {
                    VStack(alignment: .leading) {
                        Text("Reconectar automaticamente")
                        Text("Tenta reconectar túneis que caíram")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                .onChange(of: autoReconnect) { newValue in
                    PersistenceManager.shared.autoReconnect = newValue
                }
                
                Divider()
                
                // Scan interval
                HStack {
                    VStack(alignment: .leading) {
                        Text("Intervalo de scan")
                        Text("Frequência de detecção de serviços locais")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    Spacer()
                    
                    Picker("", selection: $scanInterval) {
                        ForEach(scanIntervalOptions, id: \.self) { seconds in
                            Text(formatInterval(seconds))
                                .tag(seconds)
                        }
                    }
                    .frame(width: 100)
                    .onChange(of: scanInterval) { newValue in
                        PersistenceManager.shared.scanIntervalSeconds = newValue
                        appState.portScanner.startPeriodicScan(intervalSeconds: newValue)
                    }
                }
            }
            
            Divider()
            
            // Stats
            VStack(alignment: .leading, spacing: 4) {
                Text("Estatísticas")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                HStack {
                    Text("Servidores cadastrados:")
                    Spacer()
                    Text("\(appState.servers.count)")
                        .foregroundColor(.secondary)
                }
                .font(.system(size: 12))
                
                HStack {
                    Text("Túneis configurados:")
                    Spacer()
                    Text("\(appState.tunnels.count)")
                        .foregroundColor(.secondary)
                }
                .font(.system(size: 12))
                
                HStack {
                    Text("Túneis ativos:")
                    Spacer()
                    Text("\(appState.tunnelManager.activeProcesses.count)")
                        .foregroundColor(.green)
                }
                .font(.system(size: 12))
            }
            .padding()
            .background(Color.primary.opacity(0.05))
            .cornerRadius(8)
            
            Divider()
            
            // About
            HStack {
                VStack(alignment: .leading) {
                    Text("LocalLink")
                        .font(.headline)
                    Text("v1.0.0")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                if let onClose = onClose {
                    Button("Fechar") {
                        onClose()
                    }
                    .keyboardShortcut(.escape)
                }
            }
        }
        .padding(20)
        .frame(width: 400)
    }
    
    // MARK: - Helpers
    
    private func formatInterval(_ seconds: Int) -> String {
        if seconds < 60 {
            return "\(seconds)s"
        } else {
            return "\(seconds / 60)min"
        }
    }
    
    private func setLaunchAtLogin(_ enabled: Bool) {
        PersistenceManager.shared.launchAtLogin = enabled
        
        if #available(macOS 13.0, *) {
            do {
                if enabled {
                    try SMAppService.mainApp.register()
                } else {
                    try SMAppService.mainApp.unregister()
                }
            } catch {
                print("❌ Failed to set launch at login: \(error)")
            }
        }
    }
}

// MARK: - Preview

struct PreferencesView_Previews: PreviewProvider {
    static var previews: some View {
        PreferencesView(appState: AppState.shared)
    }
}
