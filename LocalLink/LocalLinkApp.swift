import SwiftUI
import AppKit
import UserNotifications

@main
struct LocalLinkApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
    var body: some Scene {
        // Settings window (accessed via Preferences)
        Settings {
            PreferencesView(appState: AppState.shared)
        }
    }
}

// MARK: - App Delegate

class AppDelegate: NSObject, NSApplicationDelegate, ObservableObject {
    static var shared: AppDelegate!
    
    private var statusItem: NSStatusItem!
    private var popover: NSPopover!
    private var appState = AppState.shared
    
    // Window controllers
    private var serverFormWindow: NSWindow?
    private var tunnelFormWindow: NSWindow?
    private var preferencesWindow: NSWindow?
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        AppDelegate.shared = self
        
        // Hide dock icon (menu bar only app)
        NSApp.setActivationPolicy(.accessory)
        
        // Setup menu bar
        setupMenuBar()
        
        // Request notification permission
        requestNotificationPermission()
        
        print("✅ LocalLink started")
    }
    
    func applicationWillTerminate(_ notification: Notification) {
        appState.shutdown()
        print("👋 LocalLink shutting down")
    }
    
    // MARK: - Menu Bar Setup
    
    private func setupMenuBar() {
        // Create status item
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        
        if let button = statusItem.button {
            // Use template image so it adapts to light/dark menu bar
            if let image = NSImage(systemSymbolName: "link.circle.fill", accessibilityDescription: "LocalLink") {
                image.isTemplate = true
                button.image = image
            }
            button.action = #selector(togglePopover)
            button.target = self
        }
        
        // Create popover
        popover = NSPopover()
        popover.contentSize = NSSize(width: 320, height: 500)
        popover.behavior = .transient
        popover.animates = true
        popover.contentViewController = NSHostingController(
            rootView: MenuBarView(appState: appState)
        )
        
        // Observe state changes
        setupStateObservers()
    }
    
    private func setupStateObservers() {
        // Update menu bar icon based on active tunnels
        Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.updateMenuBarIcon()
        }
        
        // Observe app state changes for opening windows
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleOpenServerForm),
            name: .openServerForm,
            object: nil
        )
        
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleOpenTunnelForm),
            name: .openTunnelForm,
            object: nil
        )
        
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleOpenPreferences),
            name: .openPreferences,
            object: nil
        )
    }
    
    private func updateMenuBarIcon() {
        guard let button = statusItem.button else { return }
        
        let hasActiveTunnels = !appState.tunnelManager.activeProcesses.isEmpty
        let hasErrors = appState.tunnelManager.tunnelStatuses.values.contains { 
            if case .error = $0 { return true }
            return false
        }
        
        if hasErrors {
            button.image = NSImage(systemSymbolName: "link.circle.fill", accessibilityDescription: "LocalLink - Error")
            button.contentTintColor = .systemRed
        } else if hasActiveTunnels {
            button.image = NSImage(systemSymbolName: "link.circle.fill", accessibilityDescription: "LocalLink - Connected")
            button.contentTintColor = .systemGreen
        } else {
            button.image = NSImage(systemSymbolName: "link.circle", accessibilityDescription: "LocalLink")
            button.contentTintColor = nil
        }
    }
    
    // MARK: - Popover
    
    @objc private func togglePopover() {
        if popover.isShown {
            closePopover()
        } else {
            showPopover()
        }
    }
    
    private func showPopover() {
        if let button = statusItem.button {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            NSApp.activate(ignoringOtherApps: true)
        }
    }
    
    func closePopover() {
        popover.performClose(nil)
    }
    
    // MARK: - Window Management
    
    @objc private func handleOpenServerForm() {
        closePopover()
        openServerForm()
    }
    
    @objc private func handleOpenTunnelForm() {
        closePopover()
        openTunnelForm()
    }
    
    @objc private func handleOpenPreferences() {
        closePopover()
        openPreferences()
    }
    
    func openServerForm() {
        if serverFormWindow == nil {
            let contentView = ServerFormView(appState: appState) {
                self.serverFormWindow?.close()
            }
            
            serverFormWindow = createWindow(
                title: "Novo Servidor",
                content: contentView,
                size: NSSize(width: 420, height: 380)
            )
        }
        
        serverFormWindow?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
    
    func openTunnelForm() {
        if tunnelFormWindow == nil {
            let contentView = TunnelFormView(appState: appState) {
                self.tunnelFormWindow?.close()
            }
            
            tunnelFormWindow = createWindow(
                title: "Novo Túnel",
                content: contentView,
                size: NSSize(width: 420, height: 400)
            )
        }
        
        tunnelFormWindow?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
    
    func openPreferences() {
        if preferencesWindow == nil {
            let contentView = PreferencesView(appState: appState) {
                self.preferencesWindow?.close()
            }
            
            preferencesWindow = createWindow(
                title: "Preferências",
                content: contentView,
                size: NSSize(width: 420, height: 400)
            )
        }
        
        preferencesWindow?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
    
    private func createWindow<Content: View>(title: String, content: Content, size: NSSize) -> NSWindow {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: size.width, height: size.height),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        
        window.title = title
        window.contentViewController = NSHostingController(rootView: content)
        window.center()
        window.isReleasedWhenClosed = false
        
        return window
    }
    
    // MARK: - Notifications
    
    private func requestNotificationPermission() {
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound]) { granted, error in
            if granted {
                print("✅ Notification permission granted")
            } else if let error = error {
                print("❌ Notification permission error: \(error)")
            }
        }
    }
}

// MARK: - Notification Names

extension Notification.Name {
    static let openServerForm = Notification.Name("openServerForm")
    static let openTunnelForm = Notification.Name("openTunnelForm")
    static let openPreferences = Notification.Name("openPreferences")
}
