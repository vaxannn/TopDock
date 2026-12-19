import Foundation
import Combine

public enum SettingsTab: String, CaseIterable, Identifiable {
    case pinnedApps = "pinnedApps"
    case appearance = "appearance"
    case behavior = "behavior"
    case about = "about"

    public var id: String { rawValue }

    public func localizedTitle(for lang: AppLanguage) -> String {
        switch (self, lang) {
        case (.pinnedApps, .en): return "Apps"
        case (.pinnedApps, .hy): return "Հավելվածներ"
        case (.appearance, .en): return "Appearance"
        case (.appearance, .hy): return "Արտաքին տեսք"
        case (.behavior, .en): return "Behavior"
        case (.behavior, .hy): return "Վարքագիծ"
        case (.about, .en): return "About"
        case (.about, .hy): return "Ծրագրի մասին"
        }
    }

    public var systemIcon: String {
        switch self {
        case .pinnedApps: return "square.grid.2x2"
        case .appearance: return "slider.horizontal.3"
        case .behavior: return "gearshape.2"
        case .about: return "info.circle"
        }
    }
}

@MainActor
public final class SettingsUIState: ObservableObject {
    public static let shared = SettingsUIState()

    @Published public var selectedTab: SettingsTab = .pinnedApps
    @Published public var newAppSearchText: String = ""
}
