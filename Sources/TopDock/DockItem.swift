import Foundation
import Cocoa

public struct DockItem: Identifiable, Codable, Equatable {
    public var id: UUID
    public var name: String
    public var bundleIdentifier: String
    public var path: String

    public init(id: UUID = UUID(), name: String, bundleIdentifier: String, path: String) {
        self.id = id
        self.name = name
        self.bundleIdentifier = bundleIdentifier
        self.path = path
    }

    public var icon: NSImage {
        Self.cleanAppIcon(forPath: path, bundleIdentifier: bundleIdentifier)
    }

    public var isRunning: Bool {
        if !bundleIdentifier.isEmpty {
            return !NSRunningApplication.runningApplications(withBundleIdentifier: bundleIdentifier).isEmpty
        }
        return false
    }

    public func launch() {
        if FileManager.default.fileExists(atPath: path) {
            let url = URL(fileURLWithPath: path)
            let config = NSWorkspace.OpenConfiguration()
            config.activates = true
            NSWorkspace.shared.openApplication(at: url, configuration: config, completionHandler: nil)
        } else if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleIdentifier) {
            let config = NSWorkspace.OpenConfiguration()
            config.activates = true
            NSWorkspace.shared.openApplication(at: url, configuration: config, completionHandler: nil)
        }
    }

    /// Returns a pristine application icon without any system alias or shortcut arrow decorations.
    public static func cleanAppIcon(forPath rawPath: String, bundleIdentifier: String = "") -> NSImage {
        let originalURL = URL(fileURLWithPath: rawPath)
        let resolvedURL = originalURL.resolvingSymlinksInPath()
        let pathToUse = FileManager.default.fileExists(atPath: resolvedURL.path) ? resolvedURL.path : rawPath

        if FileManager.default.fileExists(atPath: pathToUse) {
            // Check if bundle has a direct .icns file to ensure 0% alias badges
            if let bundle = Bundle(path: pathToUse) {
                if let iconFile = bundle.infoDictionary?["CFBundleIconFile"] as? String {
                    let ext = (iconFile as NSString).pathExtension.isEmpty ? "icns" : ""
                    if let iconURL = bundle.url(forResource: iconFile, withExtension: ext),
                       let image = NSImage(contentsOf: iconURL) {
                        return image
                    }
                }
            }
            return NSWorkspace.shared.icon(forFile: pathToUse)
        }

        if !bundleIdentifier.isEmpty,
           let appUrl = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleIdentifier) {
            let resolved = appUrl.resolvingSymlinksInPath()
            if let bundle = Bundle(url: resolved) {
                if let iconFile = bundle.infoDictionary?["CFBundleIconFile"] as? String {
                    let ext = (iconFile as NSString).pathExtension.isEmpty ? "icns" : ""
                    if let iconURL = bundle.url(forResource: iconFile, withExtension: ext),
                       let image = NSImage(contentsOf: iconURL) {
                        return image
                    }
                }
            }
            return NSWorkspace.shared.icon(forFile: resolved.path)
        }

        return NSWorkspace.shared.icon(for: .application)
    }
}
