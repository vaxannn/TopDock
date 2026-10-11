import Foundation
import Cocoa
import SwiftUI
import Combine

public enum GlassMaterialStyle: String, CaseIterable, Codable {
    case liquidGlass = "Liquid Glass"
    case ultraThin = "Ultra Thin"
    case darkFrost = "Dark Frost"
    case fullBlur = "Deep Blur"

    public var nsMaterial: NSVisualEffectView.Material {
        switch self {
        case .liquidGlass: return .popover
        case .ultraThin: return .hudWindow
        case .darkFrost: return .windowBackground
        case .fullBlur: return .menu
        }
    }
}

public enum DockWidthMode: String, CaseIterable, Codable {
    case compact = "Compact"
    case medium = "Medium"
    case wide = "Wide"
    case screenWidth = "Screen Width"

    public var baseWidth: CGFloat {
        switch self {
        case .compact: return 480
        case .medium: return 680
        case .wide: return 920
        case .screenWidth: return 1200
        }
    }
}

@MainActor
public final class DockConfig: ObservableObject {
    public static let shared = DockConfig()

    private let itemsKey = "TopDock_PinnedItems"
    private let maxPerRowKey = "TopDock_MaxAppsPerRow"
    private let iconSizeKey = "TopDock_IconSize"
    private let widthModeKey = "TopDock_WidthMode"
    private let customWidthKey = "TopDock_CustomWidth"
    private let glassStyleKey = "TopDock_GlassStyle"
    private let autoHideKey = "TopDock_AutoHideOnLaunch"
    private let showRunningDotsKey = "TopDock_ShowRunningDots"
    private let launchAtLoginKey = "TopDock_LaunchAtLogin"

    @Published public var items: [DockItem] = [] {
        didSet { saveItems() }
    }

    @Published public var maxAppsPerRow: Int = 7 {
        didSet { UserDefaults.standard.set(maxAppsPerRow, forKey: maxPerRowKey) }
    }

    @Published public var iconSize: CGFloat = 54 {
        didSet { UserDefaults.standard.set(Double(iconSize), forKey: iconSizeKey) }
    }

    @Published public var widthMode: DockWidthMode = .medium {
        didSet {
            UserDefaults.standard.set(widthMode.rawValue, forKey: widthModeKey)
        }
    }

    @Published public var customWidth: CGFloat = 720 {
        didSet { UserDefaults.standard.set(Double(customWidth), forKey: customWidthKey) }
    }

    @Published public var glassStyle: GlassMaterialStyle = .liquidGlass {
        didSet { UserDefaults.standard.set(glassStyle.rawValue, forKey: glassStyleKey) }
    }

    @Published public var autoHideOnLaunch: Bool = true {
        didSet { UserDefaults.standard.set(autoHideOnLaunch, forKey: autoHideKey) }
    }

    @Published public var showRunningDots: Bool = true {
        didSet { UserDefaults.standard.set(showRunningDots, forKey: showRunningDotsKey) }
    }

    @Published public var launchAtLogin: Bool = false {
        didSet { UserDefaults.standard.set(launchAtLogin, forKey: launchAtLoginKey) }
    }

    public init() {
        loadSettings()
    }

    private func loadSettings() {
        let defaults = UserDefaults.standard

        // Max Apps Per Row (Default 7)
        let savedMax = defaults.integer(forKey: maxPerRowKey)
        self.maxAppsPerRow = savedMax > 0 ? savedMax : 7

        // Icon Size (Default 54)
        let savedSize = defaults.double(forKey: iconSizeKey)
        self.iconSize = savedSize > 24 ? CGFloat(savedSize) : 54

        // Width Mode
        if let modeRaw = defaults.string(forKey: widthModeKey),
           let mode = DockWidthMode(rawValue: modeRaw) {
            self.widthMode = mode
        } else {
            self.widthMode = .medium
        }

        let savedCustomWidth = defaults.double(forKey: customWidthKey)
        self.customWidth = savedCustomWidth > 300 ? CGFloat(savedCustomWidth) : 720

        // Glass Style
        if let glassRaw = defaults.string(forKey: glassStyleKey),
           let style = GlassMaterialStyle(rawValue: glassRaw) {
            self.glassStyle = style
        } else {
            self.glassStyle = .liquidGlass
        }

        if defaults.object(forKey: autoHideKey) != nil {
            self.autoHideOnLaunch = defaults.bool(forKey: autoHideKey)
        }

        if defaults.object(forKey: showRunningDotsKey) != nil {
            self.showRunningDots = defaults.bool(forKey: showRunningDotsKey)
        }

        self.launchAtLogin = defaults.bool(forKey: launchAtLoginKey)

        // Load Items
        if let data = defaults.data(forKey: itemsKey),
           let decoded = try? JSONDecoder().decode([DockItem].self, from: data),
           !decoded.isEmpty {
            self.items = decoded
        } else {
            self.items = defaultInstalledApps()
            saveItems()
        }
    }

    private func saveItems() {
        if let encoded = try? JSONEncoder().encode(items) {
            UserDefaults.standard.set(encoded, forKey: itemsKey)
        }
    }

    public func addItem(_ item: DockItem) {
        if !items.contains(where: { $0.path == item.path || (!item.bundleIdentifier.isEmpty && $0.bundleIdentifier == item.bundleIdentifier) }) {
            items.append(item)
        }
    }

    public func removeItem(at offsets: IndexSet) {
        items.remove(atOffsets: offsets)
    }

    public func removeItem(id: UUID) {
        items.removeAll(where: { $0.id == id })
    }

    public func moveItem(from source: IndexSet, to destination: Int) {
        items.move(fromOffsets: source, toOffset: destination)
    }

    public func moveItem(from sourceId: UUID, to targetId: UUID) {
        guard let sourceIndex = items.firstIndex(where: { $0.id == sourceId }),
              let targetIndex = items.firstIndex(where: { $0.id == targetId }),
              sourceIndex != targetIndex else { return }

        let item = items.remove(at: sourceIndex)
        items.insert(item, at: targetIndex)
    }

    @discardableResult
    public func addApplication(from url: URL) -> Bool {
        guard url.pathExtension == "app" || FileManager.default.fileExists(atPath: url.path) else { return false }
        let bundle = Bundle(url: url)
        let displayName = (bundle?.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String)
            ?? (bundle?.object(forInfoDictionaryKey: "CFBundleName") as? String)
            ?? url.deletingPathExtension().lastPathComponent
        let bundleId = bundle?.bundleIdentifier ?? ""
        let newItem = DockItem(name: displayName, bundleIdentifier: bundleId, path: url.path)
        addItem(newItem)
        return true
    }

    private func defaultInstalledApps() -> [DockItem] {
        var defaultApps: [DockItem] = []
        let candidates: [(name: String, bundleId: String, path: String)] = [
            ("Finder", "com.apple.finder", "/System/Library/CoreServices/Finder.app"),
            ("Safari", "com.apple.Safari", "/Applications/Safari.app"),
            ("Messages", "com.apple.MobileSMS", "/System/Applications/Messages.app"),
            ("Mail", "com.apple.mail", "/System/Applications/Mail.app"),
            ("Terminal", "com.apple.Terminal", "/System/Applications/Utilities/Terminal.app"),
            ("System Settings", "com.apple.systempreferences", "/System/Applications/System Settings.app"),
            ("Telegram", "ru.keepcoder.Telegram", "/Applications/Telegram.app"),
            ("Music", "com.apple.Music", "/System/Applications/Music.app")
        ]

        for candidate in candidates {
            if FileManager.default.fileExists(atPath: candidate.path) {
                defaultApps.append(DockItem(name: candidate.name, bundleIdentifier: candidate.bundleId, path: candidate.path))
            } else if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: candidate.bundleId) {
                defaultApps.append(DockItem(name: candidate.name, bundleIdentifier: candidate.bundleId, path: url.path))
            }
        }

        return defaultApps
    }
}
