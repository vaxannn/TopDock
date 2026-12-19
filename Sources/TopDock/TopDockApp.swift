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
        // Միայն մենյու բարում՝ առանց Dock-ի պատկերակի (կարգավորումները բացելիս այն ժամանակավորապես հայտնվում է)
        NSApp.setActivationPolicy(.accessory)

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

        // Գործարկվելիս (նաև համակարգչի միացման ժամանակ) dock-ի պատուհանը ավտոմատ չի բացվում.
        // այն բացվում է մենյու բարի նշանից կամ ⌥Space-ով
    }

    // Եթե ծրագիրն արդեն բաց է, ու այն նորից են բացում (Launchpad, Finder)՝ ցույց ենք տալիս dock-ը
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        DockPanelController.shared.showPanel()
        return true
    }

    // Custom single clean macOS Dock icon menu (prevents duplicate 'Settings' entries)
    func applicationDockMenu(_ sender: NSApplication) -> NSMenu? {
        let lang = DockConfig.shared.language
        let menu = NSMenu()

        let openDockItem = NSMenuItem(
            title: L10n.text("Show TopDock", hy: "Ցույց տալ TopDock-ը", lang: lang),
            action: #selector(openDockAction),
            keyEquivalent: ""
        )
        openDockItem.target = self
        menu.addItem(openDockItem)

        menu.addItem(NSMenuItem.separator())

        let settingsItem = NSMenuItem(
            title: L10n.text("Settings...", hy: "Կարգավորումներ...", lang: lang),
            action: #selector(openSettingsAction),
            keyEquivalent: ","
        )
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
