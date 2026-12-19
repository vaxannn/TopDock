import Foundation

public extension Notification.Name {
    static let topDockLanguageDidChange = Notification.Name("TopDockLanguageDidChange")
}

public enum AppLanguage: String, CaseIterable, Identifiable, Codable, Sendable {
    case en = "en"
    case hy = "hy"

    public var id: String { rawValue }

    public var shortCode: String {
        switch self {
        case .en: return "EN"
        case .hy: return "HY"
        }
    }

    public var displayName: String {
        switch self {
        case .en: return "English (EN)"
        case .hy: return "Հայերեն (HY)"
        }
    }
}

public enum L10n {
    public static func appVersion() -> String {
        (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "1.2.2"
    }

    public static func text(_ en: String, hy: String, lang: AppLanguage) -> String {
        switch lang {
        case .en: return en
        case .hy: return hy
        }
    }
}
