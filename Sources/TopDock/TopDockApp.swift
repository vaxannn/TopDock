import Cocoa
import SwiftUI

@main
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.run()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        // App starts as regular app when launched
        NSApp.setActivationPolicy(.regular)

        // Set application icon for macOS Dock
        if let iconUrl = Bundle.main.url(forResource: "AppIcon", withExtension: "icns") ?? Bundle.main.url(forResource: "AppIcon", withExtension: "png"),
           let image = NSImage(contentsOf: iconUrl) {
            NSApp.applicationIconImage = image
        } else if let appPath = Bundle.main.bundlePath as String?,
                  let image = NSWorkspace.shared.icon(forFile: appPath) as NSImage? {
            NSApp.applicationIconImage = image
        }

        StatusBarController.shared.setupStatusBar()

        // Preload app list asynchronously in background
        AppSearchManager.shared.refreshApplications()

        // Show dock panel on initial launch
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            DockPanelController.shared.showPanel()
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        NSApp.setActivationPolicy(.regular)
        DockPanelController.shared.showPanel()
        return true
    }

    // Custom single clean macOS Dock icon menu (prevents duplicate 'Settings' entries)
    func applicationDockMenu(_ sender: NSApplication) -> NSMenu? {
        let menu = NSMenu()

        let openDockItem = NSMenuItem(title: "Ցույց տալ TopDock-ը", action: #selector(openDockAction), keyEquivalent: "")
        openDockItem.target = self
        menu.addItem(openDockItem)

        menu.addItem(NSMenuItem.separator())

        let settingsItem = NSMenuItem(title: "Կարգավորումներ...", action: #selector(openSettingsAction), keyEquivalent: ",")
        settingsItem.target = self
        menu.addItem(settingsItem)

        return menu
    }

    @objc private func openDockAction() {
        DockPanelController.shared.showPanel()
    }

    @objc private func openSettingsAction() {
        SettingsWindowController.shared.showSettings()
    }
}
