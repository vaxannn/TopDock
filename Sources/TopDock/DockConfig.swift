import Foundation
import Cocoa
import SwiftUI
import Combine
import ServiceManagement

public enum GlassMaterialStyle: String, CaseIterable, Codable {
    /// Strong HUD blur + dark dim tint
    case darkGlass = "Dark Glass (Մուգ ապակի)"
    case liquidCrystal = "Liquid Crystal (Լիկվիդ Բյուրեղ)"
    case dynamicIsland = "Dynamic Island (Սև Օբսիդիան)"
    case visionSpatial = "Vision Spatial (Սփեյշլ Ակրիլ)"
    case cyberNeon = "Cyber Neon (Նեոն Շողք)"
    case pureMica = "Pure Mica (Սուպեր Մինիմալ)"

    public func localizedTitle(for lang: AppLanguage) -> String {
        switch (self, lang) {
        case (.darkGlass, .en): return "Dark Glass"
        case (.darkGlass, .hy): return "Dark Glass (Մուգ ապակի)"
        case (.liquidCrystal, .en): return "Liquid Crystal"
        case (.liquidCrystal, .hy): return "Liquid Crystal (Լիկվիդ Բյուրեղ)"
        case (.dynamicIsland, .en): return "Dynamic Island"
        case (.dynamicIsland, .hy): return "Dynamic Island (Սև Օբսիդիան)"
        case (.visionSpatial, .en): return "Vision Spatial"
        case (.visionSpatial, .hy): return "Vision Spatial (Սփեյշլ Ակրիլ)"
        case (.cyberNeon, .en): return "Cyber Neon"
        case (.cyberNeon, .hy): return "Cyber Neon (Նեոն Շողք)"
        case (.pureMica, .en): return "Pure Mica"
        case (.pureMica, .hy): return "Pure Mica (Սուպեր Մինիմալ)"
        }
    }

    public var nsMaterial: NSVisualEffectView.Material {
        switch self {
        case .darkGlass: return .hudWindow
        case .liquidCrystal: return .popover
        case .dynamicIsland: return .hudWindow
        case .visionSpatial: return .underWindowBackground
        case .cyberNeon: return .menu
        case .pureMica: return .sheet
        }
    }
}

public enum RunningDotPosition: String, CaseIterable, Codable {
    case subtleGlow = "Նուրբ լուսապսակ (Glow աուրա)"
    case topRight = "Վերևի աջ անկյուն"
    case topCenter = "Վերևի կենտրոն"

    public func localizedTitle(for lang: AppLanguage) -> String {
        switch (self, lang) {
        case (.subtleGlow, .en): return "Subtle Glow Aura"
        case (.subtleGlow, .hy): return "Նուրբ լուսապսակ (Glow աուրա)"
        case (.topRight, .en): return "Top-Right Corner"
        case (.topRight, .hy): return "Վերևի աջ անկյուն"
        case (.topCenter, .en): return "Top Center"
        case (.topCenter, .hy): return "Վերևի կենտրոն"
        }
    }
}

public enum DockWidthMode: String, CaseIterable, Codable {
    case compact = "Compact"
    case medium = "Medium"
    case wide = "Wide"
    case screenWidth = "Screen Width"

    public func localizedTitle(for lang: AppLanguage) -> String {
        switch (self, lang) {
        case (.compact, .en): return "Compact"
        case (.compact, .hy): return "Կոմպակտ"
        case (.medium, .en): return "Medium"
        case (.medium, .hy): return "Միջին"
        case (.wide, .en): return "Wide"
        case (.wide, .hy): return "Լայն"
        case (.screenWidth, .en): return "Full Width"
        case (.screenWidth, .hy): return "Էկրանի լայնք"
        }
    }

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
    private let runningDotPositionKey = "TopDock_RunningDotPosition"
    private let launchAtLoginKey = "TopDock_LaunchAtLogin"
    private let darkGlassDefaultKey = "TopDock_DarkGlassDefaultApplied"
    private let languageKey = "TopDock_Language"

    @Published public var language: AppLanguage = .en {
        didSet {
            UserDefaults.standard.set(language.rawValue, forKey: languageKey)
            NotificationCenter.default.post(name: .topDockLanguageDidChange, object: nil)
        }
    }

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

    @Published public var glassStyle: GlassMaterialStyle = .darkGlass {
        didSet { UserDefaults.standard.set(glassStyle.rawValue, forKey: glassStyleKey) }
    }

    @Published public var autoHideOnLaunch: Bool = true {
        didSet { UserDefaults.standard.set(autoHideOnLaunch, forKey: autoHideKey) }
    }

    @Published public var showRunningDots: Bool = true {
        didSet { UserDefaults.standard.set(showRunningDots, forKey: showRunningDotsKey) }
    }

    @Published public var runningDotPosition: RunningDotPosition = .subtleGlow {
        didSet { UserDefaults.standard.set(runningDotPosition.rawValue, forKey: runningDotPositionKey) }
    }

    /// Իսկապես գրանցում/հանում է macOS-ի մեկնարկի ցուցակում (SMAppService)
    @Published public var launchAtLogin: Bool = false {
        didSet {
            UserDefaults.standard.set(launchAtLogin, forKey: launchAtLoginKey)
            guard launchAtLogin != oldValue else { return }
            Self.applyLaunchAtLogin(launchAtLogin)
        }
    }

    private static func applyLaunchAtLogin(_ on: Bool) {
        let service = SMAppService.mainApp
        do {
            if on, service.status != .enabled {
                try service.register()
            } else if !on, service.status == .enabled {
                try service.unregister()
            }
        } catch {
            NSLog("TopDock: launch at login change failed: \(error)")
        }
    }

    public init() {
        loadSettings()
    }

    private func loadSettings() {
        let defaults = UserDefaults.standard

        // Language (Default: English "en")
        if let langRaw = defaults.string(forKey: languageKey),
           let lang = AppLanguage(rawValue: langRaw) {
            self.language = lang
        } else {
            self.language = .en
        }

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
        if let glassRaw = defaults.string(forKey: glassStyleKey) {
            if let style = GlassMaterialStyle(rawValue: glassRaw) {
                self.glassStyle = style
            } else if glassRaw.contains("Liquid") {
                self.glassStyle = .liquidCrystal
            } else if glassRaw.contains("Dark") || glassRaw.contains("Island") {
                self.glassStyle = .dynamicIsland
            } else if glassRaw.contains("Vision") || glassRaw.contains("Ultra") {
                self.glassStyle = .visionSpatial
            } else if glassRaw.contains("Neon") || glassRaw.contains("Deep") {
                self.glassStyle = .cyberNeon
            } else {
                self.glassStyle = .liquidCrystal
            }
        } else {
            self.glassStyle = .darkGlass
        }
        // «Մուգ ապակին» դարձավ լռելյայն՝ մեկ անգամ կիրառում ենք նաև արդեն եղած կարգավորումների վրա
        if !defaults.bool(forKey: darkGlassDefaultKey) {
            self.glassStyle = .darkGlass
            defaults.set(true, forKey: darkGlassDefaultKey)
        }

        if defaults.object(forKey: autoHideKey) != nil {
            self.autoHideOnLaunch = defaults.bool(forKey: autoHideKey)
        }

        if defaults.object(forKey: showRunningDotsKey) != nil {
            self.showRunningDots = defaults.bool(forKey: showRunningDotsKey)
        }

        if let dotPosRaw = defaults.string(forKey: runningDotPositionKey),
           let dotPos = RunningDotPosition(rawValue: dotPosRaw) {
            self.runningDotPosition = dotPos
        } else {
            self.runningDotPosition = .subtleGlow
        }

        // Ճշմարտության աղբյուրը համակարգն է։ Եթե առաջ միացված էր (հին տարբերակը միայն արժեքն էր պահում),
        // մեկ անգամ իսկապես գրանցում ենք։
        let wanted = defaults.bool(forKey: launchAtLoginKey)
        if wanted && SMAppService.mainApp.status != .enabled {
            Self.applyLaunchAtLogin(true)
        }
        self.launchAtLogin = SMAppService.mainApp.status == .enabled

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
