import Foundation
import Cocoa
import Combine

public struct DiscoveredApp: Identifiable, Equatable {
    public var id: String { path }
    public let name: String
    public let path: String
    public let bundleIdentifier: String

    public var icon: NSImage {
        DockItem.cleanAppIcon(forPath: path, bundleIdentifier: bundleIdentifier)
    }
}

@MainActor
public final class AppSearchManager: ObservableObject {
    public static let shared = AppSearchManager()

    @Published public var searchQuery: String = ""
    @Published public var searchResults: [DiscoveredApp] = []
    @Published public var isIndexing: Bool = false

    @Published public private(set) var allApps: [DiscoveredApp] = []
    private var cancellables = Set<AnyCancellable>()

    public init() {
        // Pre-populate with common standard apps so search works immediately
        self.allApps = Self.fallbackApps()

        // Debounce search query to keep typing buttery smooth
        $searchQuery
            .debounce(for: .milliseconds(40), scheduler: RunLoop.main)
            .removeDuplicates()
            .sink { [weak self] query in
                self?.performSearch(query: query)
            }
            .store(in: &cancellables)

        refreshApplications()
    }

    public func refreshApplications() {
        isIndexing = true
        Task.detached(priority: .userInitiated) { [weak self] in
            let apps = Self.scanInstalledApplications()
            await MainActor.run {
                self?.allApps = apps
                self?.isIndexing = false
                if let currentQuery = self?.searchQuery, !currentQuery.isEmpty {
                    self?.performSearch(query: currentQuery)
                }
            }
        }
    }

    public func searchApps(matching query: String) -> [DiscoveredApp] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return []
        }

        let cleanQuery = Self.normalizeSearchString(trimmed)
        let armenianTranslit = Self.transliterateArmenianToLatin(cleanQuery)

        // 1. Search in cached allApps
        var matches = allApps.filter { app in
            let cleanName = Self.normalizeSearchString(app.name)
            let cleanPath = Self.normalizeSearchString((app.path as NSString).lastPathComponent)
            let cleanBundle = Self.normalizeSearchString(app.bundleIdentifier)

            return cleanName.contains(cleanQuery) ||
                   cleanPath.contains(cleanQuery) ||
                   cleanBundle.contains(cleanQuery) ||
                   (!armenianTranslit.isEmpty && (cleanName.contains(armenianTranslit) || cleanPath.contains(armenianTranslit))) ||
                   app.name.localizedCaseInsensitiveContains(trimmed) ||
                   app.path.localizedCaseInsensitiveContains(trimmed) ||
                   app.bundleIdentifier.localizedCaseInsensitiveContains(trimmed)
        }

        // 2. Real-time direct check in /Applications and ~/Applications for newly installed apps (instant discovery)
        let liveFound = Self.quickScanForQuery(trimmed)
        for app in liveFound {
            if !matches.contains(where: { $0.path == app.path }) {
                matches.append(app)
                // Also add to allApps cache so it persists
                if !allApps.contains(where: { $0.path == app.path }) {
                    allApps.append(app)
                }
            }
        }

        // 3. Sort by relevance: exact prefix first, then alphabetical
        return matches.sorted { (a, b) -> Bool in
            let aClean = Self.normalizeSearchString(a.name)
            let bClean = Self.normalizeSearchString(b.name)
            let aStarts = aClean.hasPrefix(cleanQuery) || (!armenianTranslit.isEmpty && aClean.hasPrefix(armenianTranslit))
            let bStarts = bClean.hasPrefix(cleanQuery) || (!armenianTranslit.isEmpty && bClean.hasPrefix(armenianTranslit))
            if aStarts != bStarts {
                return aStarts && !bStarts
            }
            return a.name.localizedCaseInsensitiveCompare(b.name) == .orderedAscending
        }
    }

    private func performSearch(query: String) {
        searchResults = searchApps(matching: query)
    }

    nonisolated private static func normalizeSearchString(_ string: String) -> String {
        return string
            .lowercased()
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "-", with: "")
            .replacingOccurrences(of: "_", with: "")
            .replacingOccurrences(of: ".", with: "")
    }

    /// Transliterates Armenian keyboard or query input to Latin to match apps like "հայ" -> "hay"
    nonisolated private static func transliterateArmenianToLatin(_ armText: String) -> String {
        let text = armText.lowercased().replacingOccurrences(of: "ու", with: "u")
        let armToLat: [Character: String] = [
            "ա": "a", "բ": "b", "գ": "g", "դ": "d", "ե": "e", "զ": "z", "է": "e", "ը": "y",
            "թ": "t", "ժ": "zh", "ի": "i", "լ": "l", "խ": "kh", "ծ": "ts", "կ": "k", "հ": "h",
            "ձ": "dz", "ղ": "gh", "ճ": "ch", "մ": "m", "յ": "y", "ն": "n", "շ": "sh", "ո": "o",
            "չ": "ch", "պ": "p", "ջ": "j", "ռ": "r", "ս": "s", "վ": "v", "տ": "t", "ր": "r",
            "ց": "ts", "ւ": "u", "փ": "p", "ք": "k", "և": "ev", "օ": "o", "ֆ": "f"
        ]
        var result = ""
        for char in text {
            if let lat = armToLat[char] {
                result += lat
            } else {
                result.append(char)
            }
        }
        return result != armText.lowercased() ? result : ""
    }

    /// Performs an instantaneous direct directory check (< 2ms) to find any app freshly copied or created
    nonisolated private static func quickScanForQuery(_ query: String) -> [DiscoveredApp] {
        var results: [DiscoveredApp] = []
        let cleanQuery = normalizeSearchString(query)
        let armenianTranslit = transliterateArmenianToLatin(cleanQuery)

        let targetDirs = [
            "/Applications",
            "/System/Applications",
            "/System/Applications/Utilities",
            NSHomeDirectory() + "/Applications"
        ]

        let fm = FileManager.default
        for dir in targetDirs {
            guard let items = try? fm.contentsOfDirectory(atPath: dir) else { continue }
            for item in items where item.hasSuffix(".app") {
                let nameWithoutExt = (item as NSString).deletingPathExtension
                let cleanItem = normalizeSearchString(nameWithoutExt)

                let matches = cleanItem.contains(cleanQuery) ||
                              (!armenianTranslit.isEmpty && cleanItem.contains(armenianTranslit)) ||
                              nameWithoutExt.localizedCaseInsensitiveContains(query)

                if matches {
                    let fullPath = (dir as NSString).appendingPathComponent(item)
                    let fileURL = URL(fileURLWithPath: fullPath)
                    let bundle = Bundle(url: fileURL)
                    let displayName = (bundle?.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String)
                        ?? (bundle?.object(forInfoDictionaryKey: "CFBundleName") as? String)
                        ?? nameWithoutExt
                    let bundleId = bundle?.bundleIdentifier ?? ""

                    results.append(DiscoveredApp(name: displayName, path: fullPath, bundleIdentifier: bundleId))
                }
            }
        }
        return results
    }

    nonisolated private static func scanInstalledApplications() -> [DiscoveredApp] {
        var results: [DiscoveredApp] = []
        var seenPaths = Set<String>()

        let directories = [
            "/Applications",
            "/System/Applications",
            "/System/Applications/Utilities",
            NSHomeDirectory() + "/Applications",
            "/System/Cryptexes/App/System/Applications"
        ]

        let fm = FileManager.default
        for dir in directories {
            guard let enumerator = fm.enumerator(
                at: URL(fileURLWithPath: dir),
                includingPropertiesForKeys: nil,
                options: [.skipsHiddenFiles, .skipsPackageDescendants]
            ) else {
                continue
            }

            for case let fileURL as URL in enumerator {
                if fileURL.pathExtension == "app" {
                    let resolvedPath = fileURL.resolvingSymlinksInPath().path
                    if !seenPaths.contains(resolvedPath) && !seenPaths.contains(fileURL.path) {
                        seenPaths.insert(resolvedPath)
                        seenPaths.insert(fileURL.path)

                        let bundle = Bundle(url: fileURL)
                        let displayName = (bundle?.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String)
                            ?? (bundle?.object(forInfoDictionaryKey: "CFBundleName") as? String)
                            ?? fileURL.deletingPathExtension().lastPathComponent
                        let bundleId = bundle?.bundleIdentifier ?? ""

                        results.append(DiscoveredApp(name: displayName, path: fileURL.path, bundleIdentifier: bundleId))
                    }
                    enumerator.skipDescendants()
                }
            }
        }

        // Include any currently running applications
        for app in NSWorkspace.shared.runningApplications {
            if let bundleURL = app.bundleURL, bundleURL.pathExtension == "app" {
                let resolved = bundleURL.resolvingSymlinksInPath().path
                if !seenPaths.contains(resolved) && !seenPaths.contains(bundleURL.path) {
                    seenPaths.insert(resolved)
                    seenPaths.insert(bundleURL.path)
                    let name = app.localizedName ?? bundleURL.deletingPathExtension().lastPathComponent
                    let bundleId = app.bundleIdentifier ?? ""
                    results.append(DiscoveredApp(name: name, path: bundleURL.path, bundleIdentifier: bundleId))
                }
            }
        }

        // Merge fallback apps if not discovered
        for app in fallbackApps() {
            if !seenPaths.contains(app.path) {
                seenPaths.insert(app.path)
                results.append(app)
            }
        }

        return results.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    nonisolated private static func fallbackApps() -> [DiscoveredApp] {
        let list: [(name: String, path: String, id: String)] = [
            ("Finder", "/System/Library/CoreServices/Finder.app", "com.apple.finder"),
            ("Safari", "/Applications/Safari.app", "com.apple.Safari"),
            ("Messages", "/System/Applications/Messages.app", "com.apple.MobileSMS"),
            ("Terminal", "/System/Applications/Utilities/Terminal.app", "com.apple.Terminal"),
            ("System Settings", "/System/Applications/System Settings.app", "com.apple.systempreferences"),
            ("Mail", "/System/Applications/Mail.app", "com.apple.mail"),
            ("Music", "/System/Applications/Music.app", "com.apple.Music"),
            ("Telegram", "/Applications/Telegram.app", "ru.keepcoder.Telegram"),
            ("Notes", "/System/Applications/Notes.app", "com.apple.Notes"),
            ("Calculator", "/System/Applications/Calculator.app", "com.apple.calculator")
        ]
        return list.compactMap { item in
            if FileManager.default.fileExists(atPath: item.path) {
                return DiscoveredApp(name: item.name, path: item.path, bundleIdentifier: item.id)
            }
            return nil
        }
    }
}
