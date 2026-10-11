import Foundation
import Combine

@MainActor
public final class DockUIState: ObservableObject {
    public static let shared = DockUIState()

    @Published public var hoveredItemId: UUID? = nil
    @Published public var hoveredSearchPath: String? = nil
    @Published public var itemMarkedForDeletion: UUID? = nil
    @Published public var draggingItemId: UUID? = nil
    @Published public var isEditMode: Bool = false
    @Published public var filterRunningOnly: Bool = false
    @Published public var isSearchFocused: Bool = false
    @Published public var statusMessage: String? = nil
}
