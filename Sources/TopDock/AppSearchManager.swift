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

    public private(set) var allApps: [DiscoveredApp] = []
    private var cancellables = Set<AnyCancellable>()

    public init() {
        // Pre-populate with common standard apps so search works immediately
        self.allApps = Self.fallbackApps()

        // Debounce search query to keep typing buttery smooth
        $searchQuery
            .debounce(for: .milliseconds(50), scheduler: RunLoop.main)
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

        return allApps.filter { app in
            app.name.localizedCaseInsensitiveContains(trimmed) ||
            app.bundleIdentifier.localizedCaseInsensitiveContains(trimmed) ||
            app.path.localizedCaseInsensitiveContains(trimmed)
        }.sorted { (a, b) -> Bool in
            let aStarts = a.name.lowercased().hasPrefix(trimmed.lowercased())
            let bStarts = b.name.lowercased().hasPrefix(trimmed.lowercased())
            if aStarts != bStarts {
                return aStarts && !bStarts
            }
            return a.name.localizedCaseInsensitiveCompare(b.name) == .orderedAscending
        }
    }

    private func performSearch(query: String) {
        searchResults = searchApps(matching: query)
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
