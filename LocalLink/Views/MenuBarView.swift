import SwiftUI

// MARK: - Design System

struct DesignSystem {
    // Colors
    struct Colors {
        static let background = Color(NSColor.windowBackgroundColor)
        static let cardBackground = Color.primary.opacity(0.04)
        static let cardBackgroundHover = Color.primary.opacity(0.08)
        static let cardBackgroundActive = Color.green.opacity(0.08)
        
        static let accent = Color.blue
        static let success = Color(red: 0.2, green: 0.78, blue: 0.35)
        static let warning = Color.orange
        static let danger = Color(red: 0.95, green: 0.3, blue: 0.3)
        static let muted = Color.secondary.opacity(0.6)
        
        static let portLocal = Color(red: 0.4, green: 0.6, blue: 1.0)
        static let portRemote = Color(red: 1.0, green: 0.6, blue: 0.3)
    }
    
    // Spacing
    struct Spacing {
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 12
        static let lg: CGFloat = 16
        static let xl: CGFloat = 24
    }
    
    // Corner Radius
    struct Radius {
        static let sm: CGFloat = 6
        static let md: CGFloat = 10
        static let lg: CGFloat = 14
    }
}

// MARK: - Main View

struct MenuBarView: View {
    @ObservedObject var appState: AppState
    @ObservedObject var tunnelManager = SSHTunnelManager.shared
    @State private var hoveredTunnelId: UUID? = nil
    @State private var hoveredServerId: UUID? = nil
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HeaderView(activeCount: tunnelManager.activeProcesses.count)
            
            ScrollView(showsIndicators: false) {
                VStack(spacing: DesignSystem.Spacing.md) {
                    // Quick Status
                    if !appState.tunnels.isEmpty {
                        QuickStatusView(
                            activeCount: tunnelManager.activeProcesses.count,
                            totalCount: appState.tunnels.count
                        )
                    }
                    
                    // Tunnels Section
                    if !appState.tunnels.isEmpty {
                        SectionView(title: "Túneis", icon: "arrow.left.arrow.right") {
                            ForEach(appState.tunnels) { tunnel in
                                TunnelCardView(
                                    tunnel: tunnel,
                                    server: appState.server(for: tunnel),
                                    status: tunnelManager.status(for: tunnel),
                                    isActive: tunnelManager.isTunnelActive(tunnel),
                                    isHovered: hoveredTunnelId == tunnel.id,
                                    onToggle: { appState.toggleTunnel(tunnel) },
                                    onDelete: { appState.deleteTunnel(tunnel) }
                                )
                                .onHover { isHovered in
                                    hoveredTunnelId = isHovered ? tunnel.id : nil
                                }
                            }
                        }
                    }
                    
                    // Servers Section
                    if !appState.servers.isEmpty {
                        SectionView(title: "Servidores", icon: "server.rack") {
                            ForEach(appState.servers) { server in
                                ServerCardView(
                                    server: server,
                                    tunnelCount: appState.tunnelsForServer(server).count,
                                    activeCount: appState.tunnelsForServer(server).filter { tunnelManager.isTunnelActive($0) }.count,
                                    isHovered: hoveredServerId == server.id,
                                    onEdit: {
                                        appState.editingServer = server
                                        NotificationCenter.default.post(name: .openServerForm, object: nil)
                                    },
                                    onNewTunnel: {
                                        appState.selectedServerForTunnel = server
                                        NotificationCenter.default.post(name: .openTunnelForm, object: nil)
                                    },
                                    onDelete: { appState.deleteServer(server) }
                                )
                                .onHover { isHovered in
                                    hoveredServerId = isHovered ? server.id : nil
                                }
                            }
                        }
                    }
                    
                    // Detected Services
                    if !appState.localServices.isEmpty {
                        SectionView(
                            title: "Detectados",
                            icon: "magnifyingglass",
                            trailing: {
                                Button(action: { appState.portScanner.scan() }) {
                                    Image(systemName: "arrow.clockwise")
                                        .font(.system(size: 10, weight: .medium))
                                        .foregroundColor(DesignSystem.Colors.muted)
                                }
                                .buttonStyle(.plain)
                            }
                        ) {
                            DetectedServicesGrid(
                                services: appState.localServices,
                                servers: appState.servers,
                                existingPorts: Set(appState.tunnels.map { $0.localPort }),
                                onCreateTunnel: { service, server in
                                    appState.prefilledLocalPort = service.port
                                    appState.selectedServerForTunnel = server
                                    NotificationCenter.default.post(name: .openTunnelForm, object: nil)
                                }
                            )
                        }
                    }
                }
                .padding(DesignSystem.Spacing.md)
            }
            
            // Footer Actions
            FooterView(
                hasServers: !appState.servers.isEmpty,
                onAddServer: {
                    appState.editingServer = nil
                    NotificationCenter.default.post(name: .openServerForm, object: nil)
                },
                onAddTunnel: {
                    appState.editingTunnel = nil
                    appState.selectedServerForTunnel = appState.servers.first
                    NotificationCenter.default.post(name: .openTunnelForm, object: nil)
                },
                onOpenPreferences: {
                    NotificationCenter.default.post(name: .openPreferences, object: nil)
                },
                onQuit: {
                    appState.shutdown()
                    NSApplication.shared.terminate(nil)
                }
            )
        }
        .frame(width: 320)
        .frame(maxHeight: 480)
        .background(DesignSystem.Colors.background)
    }
}

// MARK: - Header View

struct HeaderView: View {
    let activeCount: Int
    
    var body: some View {
        HStack(spacing: DesignSystem.Spacing.sm) {
            // Logo
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color.blue, Color.blue.opacity(0.7)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 28, height: 28)
                
                Image(systemName: "link")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.white)
            }
            
            Text("LocalLink")
                .font(.system(size: 14, weight: .semibold))
            
            Spacer()
            
            // Status pill
            if activeCount > 0 {
                HStack(spacing: 4) {
                    Circle()
                        .fill(DesignSystem.Colors.success)
                        .frame(width: 6, height: 6)
                    Text("\(activeCount) ativo\(activeCount > 1 ? "s" : "")")
                        .font(.system(size: 11, weight: .medium))
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(DesignSystem.Colors.success.opacity(0.12))
                .foregroundColor(DesignSystem.Colors.success)
                .cornerRadius(DesignSystem.Radius.lg)
            }
        }
        .padding(.horizontal, DesignSystem.Spacing.md)
        .padding(.vertical, DesignSystem.Spacing.md)
        .background(DesignSystem.Colors.background)
    }
}

// MARK: - Quick Status View

struct QuickStatusView: View {
    let activeCount: Int
    let totalCount: Int
    
    var body: some View {
        HStack(spacing: DesignSystem.Spacing.md) {
            StatusPill(
                value: "\(activeCount)",
                label: "Ativos",
                color: DesignSystem.Colors.success
            )
            
            StatusPill(
                value: "\(totalCount - activeCount)",
                label: "Parados",
                color: DesignSystem.Colors.muted
            )
        }
    }
}

struct StatusPill: View {
    let value: String
    let label: String
    let color: Color
    
    var body: some View {
        HStack(spacing: DesignSystem.Spacing.xs) {
            Text(value)
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundColor(color)
            
            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(DesignSystem.Colors.muted)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, DesignSystem.Spacing.sm)
        .background(DesignSystem.Colors.cardBackground)
        .cornerRadius(DesignSystem.Radius.md)
    }
}

// MARK: - Section View

struct SectionView<Content: View, Trailing: View>: View {
    let title: String
    let icon: String
    let trailing: () -> Trailing
    let content: () -> Content
    
    init(
        title: String,
        icon: String,
        @ViewBuilder trailing: @escaping () -> Trailing = { EmptyView() },
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.title = title
        self.icon = icon
        self.trailing = trailing
        self.content = content
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            HStack {
                Image(systemName: icon)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundColor(DesignSystem.Colors.muted)
                
                Text(title.uppercased())
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .foregroundColor(DesignSystem.Colors.muted)
                    .tracking(0.5)
                
                Spacer()
                
                trailing()
            }
            
            VStack(spacing: DesignSystem.Spacing.sm) {
                content()
            }
        }
    }
}

// MARK: - Tunnel Card View

struct TunnelCardView: View {
    let tunnel: Tunnel
    let server: Server?
    let status: TunnelStatus
    let isActive: Bool
    let isHovered: Bool
    let onToggle: () -> Void
    let onDelete: () -> Void
    
    var body: some View {
        HStack(spacing: DesignSystem.Spacing.md) {
            // Status indicator with animation
            ZStack {
                Circle()
                    .fill(statusColor.opacity(0.2))
                    .frame(width: 32, height: 32)
                
                Circle()
                    .fill(statusColor)
                    .frame(width: 10, height: 10)
                
                if status == .connecting {
                    Circle()
                        .stroke(statusColor.opacity(0.5), lineWidth: 2)
                        .frame(width: 24, height: 24)
                        .rotationEffect(.degrees(isActive ? 360 : 0))
                        .animation(.linear(duration: 1).repeatForever(autoreverses: false), value: isActive)
                }
            }
            
            // Port info
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(String(tunnel.localPort))
                        .font(.system(size: 15, weight: .bold, design: .monospaced))
                        .foregroundColor(DesignSystem.Colors.portLocal)
                    
                    Image(systemName: "arrow.right")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(DesignSystem.Colors.muted)
                    
                    Text(String(tunnel.remotePort))
                        .font(.system(size: 15, weight: .bold, design: .monospaced))
                        .foregroundColor(DesignSystem.Colors.portRemote)
                }
                
                if let server = server {
                    Text(server.name)
                        .font(.system(size: 11))
                        .foregroundColor(DesignSystem.Colors.muted)
                }
            }
            
            Spacer()
            
            // Actions - fixed position, no animation that could cause accidental clicks
            HStack(spacing: DesignSystem.Spacing.sm) {
                // Toggle button
                Button(action: onToggle) {
                    Image(systemName: isActive ? "pause.fill" : "play.fill")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(isActive ? DesignSystem.Colors.warning : DesignSystem.Colors.success)
                        .frame(width: 28, height: 28)
                        .background(
                            (isActive ? DesignSystem.Colors.warning : DesignSystem.Colors.success).opacity(0.12)
                        )
                        .cornerRadius(DesignSystem.Radius.sm)
                }
                .buttonStyle(.plain)
                
                // Context menu for delete (safer - requires intentional click)
                Menu {
                    Button(role: .destructive, action: onDelete) {
                        Label("Excluir Túnel", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(DesignSystem.Colors.muted)
                        .frame(width: 28, height: 28)
                        .contentShape(Rectangle())
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .frame(width: 28)
            }
        }
        .padding(DesignSystem.Spacing.md)
        .background(
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(isActive ? DesignSystem.Colors.cardBackgroundActive : DesignSystem.Colors.cardBackground)
        )
        .overlay(
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .stroke(
                    isActive ? DesignSystem.Colors.success.opacity(0.3) : Color.clear,
                    lineWidth: 1
                )
        )
    }
    
    private var statusColor: Color {
        switch status {
        case .disconnected: return DesignSystem.Colors.muted
        case .connecting: return DesignSystem.Colors.warning
        case .connected: return DesignSystem.Colors.success
        case .error: return DesignSystem.Colors.danger
        }
    }
}

// MARK: - Server Card View

struct ServerCardView: View {
    let server: Server
    let tunnelCount: Int
    let activeCount: Int
    let isHovered: Bool
    let onEdit: () -> Void
    let onNewTunnel: () -> Void
    let onDelete: () -> Void
    
    var body: some View {
        HStack(spacing: DesignSystem.Spacing.md) {
            // Server icon
            ZStack {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.sm)
                    .fill(DesignSystem.Colors.accent.opacity(0.1))
                    .frame(width: 32, height: 32)
                
                Image(systemName: "server.rack")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(DesignSystem.Colors.accent)
            }
            
            // Server info
            VStack(alignment: .leading, spacing: 2) {
                Text(server.name)
                    .font(.system(size: 13, weight: .medium))
                
                Text("\(server.username)@\(server.host)")
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(DesignSystem.Colors.muted)
            }
            
            Spacer()
            
            // Tunnel count badge
            if tunnelCount > 0 {
                HStack(spacing: 3) {
                    if activeCount > 0 {
                        Circle()
                            .fill(DesignSystem.Colors.success)
                            .frame(width: 5, height: 5)
                    }
                    Text("\(tunnelCount)")
                        .font(.system(size: 11, weight: .semibold))
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 3)
                .background(DesignSystem.Colors.cardBackground)
                .cornerRadius(DesignSystem.Radius.sm)
                .foregroundColor(activeCount > 0 ? DesignSystem.Colors.success : DesignSystem.Colors.muted)
            }
            
            // Context menu
            Menu {
                Button(action: onNewTunnel) {
                    Label("Novo Túnel", systemImage: "plus")
                }
                Button(action: onEdit) {
                    Label("Editar", systemImage: "pencil")
                }
                Divider()
                Button(role: .destructive, action: onDelete) {
                    Label("Remover", systemImage: "trash")
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(DesignSystem.Colors.muted)
                    .frame(width: 28, height: 28)
                    .contentShape(Rectangle())
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .frame(width: 28)
        }
        .padding(DesignSystem.Spacing.md)
        .background(
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(isHovered ? DesignSystem.Colors.cardBackgroundHover : DesignSystem.Colors.cardBackground)
        )
        .animation(.easeInOut(duration: 0.1), value: isHovered)
    }
}

// MARK: - Detected Services Grid

struct DetectedServicesGrid: View {
    let services: [LocalService]
    let servers: [Server]
    let existingPorts: Set<Int>
    let onCreateTunnel: (LocalService, Server) -> Void
    
    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: DesignSystem.Spacing.sm) {
            ForEach(services.prefix(6)) { service in
                DetectedServiceChip(
                    service: service,
                    hasExistingTunnel: existingPorts.contains(service.port),
                    servers: servers,
                    onCreateTunnel: { server in
                        onCreateTunnel(service, server)
                    }
                )
            }
        }
    }
}

struct DetectedServiceChip: View {
    let service: LocalService
    let hasExistingTunnel: Bool
    let servers: [Server]
    let onCreateTunnel: (Server) -> Void
    
    var body: some View {
        HStack(spacing: DesignSystem.Spacing.xs) {
            Text(service.icon)
                .font(.system(size: 12))
            
            Text(String(service.port))
                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                .foregroundColor(DesignSystem.Colors.portLocal)
            
            Spacer()
            
            if hasExistingTunnel {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 10))
                    .foregroundColor(DesignSystem.Colors.success)
            } else if !servers.isEmpty {
                Menu {
                    ForEach(servers) { server in
                        Button(server.name) {
                            onCreateTunnel(server)
                        }
                    }
                } label: {
                    Image(systemName: "plus.circle")
                        .font(.system(size: 10))
                        .foregroundColor(DesignSystem.Colors.accent)
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
            }
        }
        .padding(.horizontal, DesignSystem.Spacing.sm)
        .padding(.vertical, DesignSystem.Spacing.sm)
        .background(DesignSystem.Colors.cardBackground)
        .cornerRadius(DesignSystem.Radius.sm)
    }
}

// MARK: - Footer View

struct FooterView: View {
    let hasServers: Bool
    let onAddServer: () -> Void
    let onAddTunnel: () -> Void
    let onOpenPreferences: () -> Void
    let onQuit: () -> Void
    
    var body: some View {
        VStack(spacing: 0) {
            Divider()
            
            HStack(spacing: DesignSystem.Spacing.sm) {
                // Add buttons
                Menu {
                    Button(action: onAddServer) {
                        Label("Novo Servidor", systemImage: "server.rack")
                    }
                    if hasServers {
                        Button(action: onAddTunnel) {
                            Label("Novo Túnel", systemImage: "arrow.left.arrow.right")
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "plus")
                            .font(.system(size: 10, weight: .bold))
                        Text("Adicionar")
                            .font(.system(size: 11, weight: .medium))
                    }
                    .foregroundColor(DesignSystem.Colors.accent)
                    .padding(.horizontal, DesignSystem.Spacing.sm)
                    .padding(.vertical, DesignSystem.Spacing.xs)
                    .background(DesignSystem.Colors.accent.opacity(0.1))
                    .cornerRadius(DesignSystem.Radius.sm)
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                
                Spacer()
                
                // Settings
                Button(action: onOpenPreferences) {
                    Image(systemName: "gear")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(DesignSystem.Colors.muted)
                }
                .buttonStyle(.plain)
                
                // Quit
                Button(action: onQuit) {
                    Image(systemName: "power")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(DesignSystem.Colors.danger.opacity(0.7))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, DesignSystem.Spacing.md)
            .padding(.vertical, DesignSystem.Spacing.sm)
        }
        .background(DesignSystem.Colors.background)
    }
}

// MARK: - Preview

struct MenuBarView_Previews: PreviewProvider {
    static var previews: some View {
        MenuBarView(appState: AppState.shared)
    }
}
