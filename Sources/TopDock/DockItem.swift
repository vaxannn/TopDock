import Foundation
import Cocoa

/// High-performance in-memory cache for application icons to avoid redundant disk I/O on every render cycle.
public final class AppIconCache: @unchecked Sendable {
    public static let shared = AppIconCache()
    private let cache = NSCache<NSString, NSImage>()

    private init() {
        cache.countLimit = 300
    }

    public func icon(forPath path: String, bundleIdentifier: String = "") -> NSImage {
        let key = "\(path)|\(bundleIdentifier)" as NSString
        if let cached = cache.object(forKey: key) {
            return cached
        }
        let image = DockItem.cleanAppIcon(forPath: path, bundleIdentifier: bundleIdentifier)
        cache.setObject(image, forKey: key)
        return image
    }

    public func clear() {
        cache.removeAllObjects()
    }
}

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
        AppIconCache.shared.icon(forPath: path, bundleIdentifier: bundleIdentifier)
    }

    public var isRunning: Bool {
        if !bundleIdentifier.isEmpty {
            let running = !NSRunningApplication.runningApplications(withBundleIdentifier: bundleIdentifier).isEmpty
            if running { return true }
        }
        let appName = (path as NSString).lastPathComponent
        return NSWorkspace.shared.runningApplications.contains { app in
            app.bundleURL?.lastPathComponent == appName ||
            app.localizedName == name
        }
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

    /// Detects if an application icon is square with opaque sharp corners (e.g. AndroidHub or non-standard apps)
    public static func isSquareIcon(_ image: NSImage) -> Bool {
        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: 16,
            pixelsHigh: 16,
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        ) else { return false }

        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        image.draw(in: NSRect(x: 0, y: 0, width: 16, height: 16), from: .zero, operation: .copy, fraction: 1.0)
        NSGraphicsContext.restoreGraphicsState()

        let corners = [(0, 0), (15, 0), (0, 15), (15, 15)]
        var opaqueCorners = 0
        for (x, y) in corners {
            if let a = rep.colorAt(x: x, y: y)?.alphaComponent, a > 0.25 {
                opaqueCorners += 1
            }
        }
        return opaqueCorners >= 3
    }

    /// Masks a raw square icon into the standard macOS squircle shape matching Safari, Mail, and Messages
    public static func maskToSquircleStandard(_ image: NSImage, targetSize: CGFloat = 512) -> NSImage {
        let size = NSSize(width: targetSize, height: targetSize)
        let newImage = NSImage(size: size)
        newImage.lockFocus()

        // macOS standard icon inset is ~8.6% on each side so the squircle matches standard icons
        let inset = targetSize * 0.086
        let rect = NSRect(x: inset, y: inset, width: targetSize - 2 * inset, height: targetSize - 2 * inset)
        let cornerRadius = rect.width * 0.2238

        // Draw subtle macOS-style drop shadow
        let shadow = NSShadow()
        shadow.shadowBlurRadius = targetSize * 0.035
        shadow.shadowOffset = NSSize(width: 0, height: -targetSize * 0.015)
        shadow.shadowColor = NSColor.black.withAlphaComponent(0.28)

        NSGraphicsContext.saveGraphicsState()
        shadow.set()
        let shadowPath = NSBezierPath(roundedRect: rect, xRadius: cornerRadius, yRadius: cornerRadius)
        NSColor.black.setFill()
        shadowPath.fill()
        NSGraphicsContext.restoreGraphicsState()

        // Clip and draw image inside squircle
        NSGraphicsContext.saveGraphicsState()
        let clipPath = NSBezierPath(roundedRect: rect, xRadius: cornerRadius, yRadius: cornerRadius)
        clipPath.addClip()
        image.draw(in: rect, from: .zero, operation: .sourceOver, fraction: 1.0)

        // Subtle specular border stroke
        NSColor.white.withAlphaComponent(0.12).setStroke()
        clipPath.lineWidth = 1.0
        clipPath.stroke()
        NSGraphicsContext.restoreGraphicsState()

        newImage.unlockFocus()
        return newImage
    }

    public static func postProcessIfNeeded(_ image: NSImage) -> NSImage {
        if isSquareIcon(image) {
            return maskToSquircleStandard(image)
        }
        return image
    }

    /// Returns a pristine application icon without any system alias or shortcut arrow decorations.
    /// If the icon is an unmasked square (like AndroidHub), it masks it into standard macOS squircle shape.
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
                        return postProcessIfNeeded(image)
                    }
                }
            }
            return postProcessIfNeeded(NSWorkspace.shared.icon(forFile: pathToUse))
        }

        if !bundleIdentifier.isEmpty,
           let appUrl = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleIdentifier) {
            let resolved = appUrl.resolvingSymlinksInPath()
            if let bundle = Bundle(url: resolved) {
                if let iconFile = bundle.infoDictionary?["CFBundleIconFile"] as? String {
                    let ext = (iconFile as NSString).pathExtension.isEmpty ? "icns" : ""
                    if let iconURL = bundle.url(forResource: iconFile, withExtension: ext),
                       let image = NSImage(contentsOf: iconURL) {
                        return postProcessIfNeeded(image)
                    }
                }
            }
            return postProcessIfNeeded(NSWorkspace.shared.icon(forFile: resolved.path))
        }

        return postProcessIfNeeded(NSWorkspace.shared.icon(for: .application))
    }
}
