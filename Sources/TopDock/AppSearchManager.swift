import Foundation
import Cocoa
import Combine

public struct DiscoveredApp: Identifiable, Equatable {
    public var id: String { path }
    public let name: String
    public let path: String
    public let bundleIdentifier: String

    public var icon: NSImage {
        NSWorkspace.shared.icon(forFile: path)
    }
}

@MainActor
public final class AppSearchManager: ObservableObject {
    public static let shared = AppSearchManager()

    @Published public var searchQuery: String = ""
    @Published public var searchResults: [DiscoveredApp] = []
    @Published public var isIndexing: Bool = false

    private var allApps: [DiscoveredApp] = []
    private var cancellables = Set<AnyCancellable>()

    public init() {
        // Debounce search query to keep typing buttery smooth
        $searchQuery
            .debounce(for: .milliseconds(80), scheduler: RunLoop.main)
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

    private func performSearch(query: String) {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !trimmed.isEmpty else {
            searchResults = []
            return
        }

        searchResults = allApps.filter { app in
            app.name.lowercased().contains(trimmed) ||
            app.bundleIdentifier.lowercased().contains(trimmed)
        }.sorted { (a, b) -> Bool in
            let aStarts = a.name.lowercased().hasPrefix(trimmed)
            let bStarts = b.name.lowercased().hasPrefix(trimmed)
            if aStarts != bStarts {
                return aStarts && !bStarts
            }
            return a.name.localizedCaseInsensitiveCompare(b.name) == .orderedAscending
        }
    }

    nonisolated private static func scanInstalledApplications() -> [DiscoveredApp] {
        var results: [DiscoveredApp] = []
        var seenPaths = Set<String>()

        let directories = [
            "/Applications",
            "/Applications/Utilities",
            "/System/Applications",
            "/System/Applications/Utilities",
            NSHomeDirectory() + "/Applications",
            "/System/Cryptexes/App/System/Applications"
        ]

        let fm = FileManager.default
        for dir in directories {
            guard let enumerator = fm.enumerator(at: URL(fileURLWithPath: dir),
                                                 includingPropertiesForKeys: [.isApplicationKey],
                                                 options: [.skipsSubdirectoryDescendants, .skipsHiddenFiles]) else {
                continue
            }

            for case let fileURL as URL in enumerator {
                if fileURL.pathExtension == "app" {
                    let path = fileURL.path
                    if !seenPaths.contains(path) {
                        seenPaths.insert(path)
                        let bundle = Bundle(url: fileURL)
                        let displayName = (bundle?.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String)
                            ?? (bundle?.object(forInfoDictionaryKey: "CFBundleName") as? String)
                            ?? fileURL.deletingPathExtension().lastPathComponent
                        let bundleId = bundle?.bundleIdentifier ?? ""

                        results.append(DiscoveredApp(name: displayName, path: path, bundleIdentifier: bundleId))
                    }
                }
            }
        }

        return results.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }
}
