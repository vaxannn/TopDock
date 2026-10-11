import Foundation
import Combine

public enum SettingsTab: String, CaseIterable, Identifiable {
    case pinnedApps = "Հավելվածներ"
    case appearance = "Արտաքին տեսք"
    case behavior = "Վարքագիծ"
    case about = "Ծրագրի մասին"

    public var id: String { rawValue }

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
