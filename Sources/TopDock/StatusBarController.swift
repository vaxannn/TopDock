import Cocoa
import SwiftUI

@MainActor
public final class StatusBarController: NSObject {
    public static let shared = StatusBarController()

    private var statusItem: NSStatusItem!
    private var eventMonitor: Any?

    public func setupStatusBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        if let button = statusItem.button {
            let image = Self.createTopDockStatusBarImage()
            button.image = image
            button.action = #selector(statusBarButtonClicked(_:))
            button.target = self
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
            button.toolTip = "TopDock - Սեղմեք բացելու համար"
        }

        // Global hotkey monitor for Option + Space
        eventMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { event in
            if event.modifierFlags.contains(.option) && event.keyCode == 49 { // 49 is Space
                Task { @MainActor in
                    DockPanelController.shared.togglePanel()
                }
            }
        }
    }

    @objc private func statusBarButtonClicked(_ sender: NSStatusBarButton) {
        let event = NSApp.currentEvent

        if event?.type == .rightMouseUp {
            showContextMenu(for: sender)
        } else {
            DockPanelController.shared.togglePanel(relativeTo: sender)
        }
    }

    private func showContextMenu(for button: NSStatusBarButton) {
        let menu = NSMenu()

        let toggleItem = NSMenuItem(
            title: DockPanelController.shared.isVisible ? "Թաքցնել TopDock-ը" : "Ցույց տալ TopDock-ը",
            action: #selector(toggleFromMenu),
            keyEquivalent: ""
        )
        toggleItem.target = self
        menu.addItem(toggleItem)

        menu.addItem(NSMenuItem.separator())

        let settingsItem = NSMenuItem(
            title: "Կարգավորումներ...",
            action: #selector(openSettingsFromMenu),
            keyEquivalent: ","
        )
        settingsItem.target = self
        menu.addItem(settingsItem)

        menu.addItem(NSMenuItem.separator())

        let quitItem = NSMenuItem(
            title: "Փակել TopDock-ը",
            action: #selector(quitApp),
            keyEquivalent: "q"
        )
        quitItem.target = self
        menu.addItem(quitItem)

        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil // Reset so regular left click works again
    }

    @objc private func toggleFromMenu() {
        DockPanelController.shared.togglePanel(relativeTo: statusItem.button)
    }

    @objc private func openSettingsFromMenu() {
        SettingsWindowController.shared.showSettings()
    }

    @objc private func quitApp() {
        NSApplication.shared.terminate(nil)
    }

    /// Generates the menu bar icon matching Apple's `dock.rectangle` with the dock shelf located at the TOP.
    public static func createTopDockStatusBarImage() -> NSImage {
        if let base = NSImage(systemSymbolName: "dock.rectangle", accessibilityDescription: "TopDock") {
            let config = NSImage.SymbolConfiguration(pointSize: 15, weight: .regular)
            let symbol = base.withSymbolConfiguration(config) ?? base
            let size = symbol.size
            let inverted = NSImage(size: size, flipped: false) { rect in
                guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
                ctx.saveGState()
                ctx.translateBy(x: 0, y: size.height)
                ctx.scaleBy(x: 1.0, y: -1.0)
                symbol.draw(in: rect)
                ctx.restoreGState()
                return true
            }
            inverted.isTemplate = true
            return inverted
        }

        // Fallback custom vector drawing
        let size = CGSize(width: 20, height: 16)
        let fallback = NSImage(size: size, flipped: false) { rect in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            ctx.setLineWidth(1.6)
            ctx.setStrokeColor(NSColor.black.cgColor)
            ctx.setFillColor(NSColor.black.cgColor)
            let outer = CGPath(roundedRect: CGRect(x: 1.5, y: 1.5, width: 17, height: 13), cornerWidth: 3.2, cornerHeight: 3.2, transform: nil)
            ctx.addPath(outer)
            ctx.strokePath()
            let dock = CGPath(roundedRect: CGRect(x: 4.2, y: 8.8, width: 11.6, height: 3.2), cornerWidth: 1.0, cornerHeight: 1.0, transform: nil)
            ctx.addPath(dock)
            ctx.fillPath()
            return true
        }
        fallback.isTemplate = true
        return fallback
    }
}
