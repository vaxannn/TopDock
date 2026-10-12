import Cocoa
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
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
}

@main
struct TopDockApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        Settings {
            EmptyView()
                .frame(width: 0, height: 0)
        }
    }
}
