import Cocoa
import SwiftUI

@MainActor
public final class SettingsWindowController: NSObject, NSWindowDelegate {
    public static let shared = SettingsWindowController()

    private var window: NSWindow?

    public func showSettings() {
        // When settings is opened, show as regular app in macOS Dock with icon
        NSApp.setActivationPolicy(.regular)

        if let iconUrl = Bundle.main.url(forResource: "AppIcon", withExtension: "icns") ?? Bundle.main.url(forResource: "AppIcon", withExtension: "png"),
           let image = NSImage(contentsOf: iconUrl) {
            NSApp.applicationIconImage = image
        }

        if let win = window {
            win.title = L10n.text("TopDock Settings", hy: "TopDock Կարգավորումներ", lang: DockConfig.shared.language)
            win.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let contentView = SettingsView(config: .shared, searchManager: .shared)
        let hostingController = NSHostingController(rootView: contentView)

        let win = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 760, height: 540),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )

        win.center()
        win.title = L10n.text("TopDock Settings", hy: "TopDock Կարգավորումներ", lang: DockConfig.shared.language)
        win.contentViewController = hostingController
        win.isReleasedWhenClosed = false
        win.delegate = self
        win.titleVisibility = .hidden
        win.titlebarAppearsTransparent = true
        win.backgroundColor = .clear
        win.isOpaque = false
        win.hasShadow = true
        win.isMovableByWindowBackground = true

        // Directly attach handler to close button so clicking (X) immediately triggers
        if let closeBtn = win.standardWindowButton(.closeButton) {
            closeBtn.target = self
            closeBtn.action = #selector(handleCloseButtonClicked)
        }

        self.window = win
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(updateWindowTitle),
            name: .topDockLanguageDidChange,
            object: nil
        )
        win.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func updateWindowTitle() {
        window?.title = L10n.text("TopDock Settings", hy: "TopDock Կարգավորումներ", lang: DockConfig.shared.language)
    }

    @objc private func handleCloseButtonClicked() {
        closeSettingsAndHideFromDock()
    }

    public func windowShouldClose(_ sender: NSWindow) -> Bool {
        closeSettingsAndHideFromDock()
        return false
    }

    public func windowWillClose(_ notification: Notification) {
        closeSettingsAndHideFromDock()
    }

    public func closeSettingsAndHideFromDock() {
        window?.orderOut(nil)

        // Deactivate app so focus transitions away from TopDock
        NSApp.deactivate()

        // Switch to accessory mode so dock tile and running dot disappear from macOS Dock
        NSApp.setActivationPolicy(.accessory)
    }
}
