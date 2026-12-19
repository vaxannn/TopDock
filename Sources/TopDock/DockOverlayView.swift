import SwiftUI
import Cocoa
import UniformTypeIdentifiers

// MARK: - Main Dock Overlay View
public struct DockOverlayView: View {
    @ObservedObject var config: DockConfig
    @ObservedObject var searchManager: AppSearchManager
    @ObservedObject var uiState: DockUIState = .shared

    var onLaunchApp: () -> Void
    var onOpenSettings: () -> Void

    // Dynamic columns count to center apps properly and avoid wide empty right void
    private var columns: [GridItem] {
        let itemWidth: CGFloat = config.iconSize + 22
        let count = max(1, min(config.maxAppsPerRow, displayedItems.count))
        return Array(repeating: GridItem(.fixed(itemWidth), spacing: 12), count: count)
    }

    private var displayedItems: [DockItem] {
        if uiState.filterRunningOnly {
            return config.items.filter { $0.isRunning }
        }
        return config.items
    }

    private var runningCount: Int {
        config.items.filter { $0.isRunning }.count
    }

    public init(
        config: DockConfig = .shared,
        searchManager: AppSearchManager = .shared,
        uiState: DockUIState = .shared,
        onLaunchApp: @escaping () -> Void = {},
        onOpenSettings: @escaping () -> Void = {}
    ) {
        self.config = config
        self.searchManager = searchManager
        self.uiState = uiState
        self.onLaunchApp = onLaunchApp
        self.onOpenSettings = onOpenSettings
    }

    public var body: some View {
        ZStack {
            // Ultra-Transparent Frosted Glass Blur Base
            VisualEffectView(material: config.glassStyle.nsMaterial, blendingMode: .behindWindow)
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))

            // Dynamic Glass Overlay & Border corresponding to selected aesthetic
            glassStyleOverlay
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))

            VStack(spacing: 8) {
                // Top Control & Search Bar (Concept 3: Ultra-Pill Minimal)
                HStack(spacing: 10) {
                    // Search Pill (Left side, compact & expandable)
                    HStack(spacing: 6) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 10.5, weight: .medium))
                            .foregroundColor(searchManager.searchQuery.isEmpty ? .white.opacity(0.45) : .cyan)

                        TextField(
                            L10n.text("Search apps...", hy: "Որոնել հավելված...", lang: config.language),
                            text: $searchManager.searchQuery
                        )
                            .textFieldStyle(.plain)
                            .font(.system(size: 11))
                            .foregroundColor(.white)
                            .onSubmit {
                                addFirstSearchResult()
                            }

                        if !searchManager.searchQuery.isEmpty {
                            Button(action: {
                                withAnimation(.easeOut(duration: 0.15)) {
                                    searchManager.searchQuery = ""
                                }
                            }) {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.system(size: 10))
                                    .foregroundColor(.white.opacity(0.55))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(
                        Capsule()
                            .fill(searchManager.searchQuery.isEmpty ? Color.white.opacity(0.06) : Color.white.opacity(0.10))
                            .overlay(
                                Capsule()
                                    .stroke(searchManager.searchQuery.isEmpty ? Color.white.opacity(0.08) : Color.cyan.opacity(0.45), lineWidth: 0.5)
                            )
                    )

                    Spacer(minLength: 8)

                    // Minimalist Circular Action Buttons (Concept 3)
                    HStack(spacing: 6) {
                        // Add Custom File From Finder Button
                        Button(action: selectCustomAppFromFinder) {
                            Image(systemName: "plus")
                                .font(.system(size: 10.5, weight: .semibold))
                                .foregroundColor(.white.opacity(0.85))
                                .frame(width: 24, height: 24)
                                .background(
                                    Circle()
                                        .fill(Color.white.opacity(0.06))
                                        .overlay(Circle().stroke(Color.white.opacity(0.08), lineWidth: 0.5))
                                )
                        }
                        .buttonStyle(.plain)
                        .help(L10n.text("Add app from Finder", hy: "Ավելացնել հավելված Finder-ից", lang: config.language))

                        // Edit / Reorder Mode Button
                        Button(action: {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                                uiState.isEditMode.toggle()
                                if !uiState.isEditMode {
                                    uiState.itemMarkedForDeletion = nil
                                }
                            }
                        }) {
                            Image(systemName: uiState.isEditMode ? "checkmark" : "arrow.up.and.down.and.arrow.left.and.right")
                                .font(.system(size: 9.5, weight: .medium))
                                .foregroundColor(uiState.isEditMode ? .cyan : .white.opacity(0.85))
                                .frame(width: 24, height: 24)
                                .background(
                                    Circle()
                                        .fill(uiState.isEditMode ? Color.cyan.opacity(0.2) : Color.white.opacity(0.06))
                                        .overlay(Circle().stroke(uiState.isEditMode ? Color.cyan.opacity(0.4) : Color.white.opacity(0.08), lineWidth: 0.5))
                                )
                        }
                        .buttonStyle(.plain)
                        .help(
                            uiState.isEditMode
                                ? L10n.text("Finish editing", hy: "Ավարտել կարգավորումը", lang: config.language)
                                : L10n.text("Edit & reorder", hy: "Կարգավորման ռեժիմ", lang: config.language)
                        )

                        // Settings Button
                        Button(action: onOpenSettings) {
                            Image(systemName: "gearshape.fill")
                                .font(.system(size: 10))
                                .foregroundColor(.white.opacity(0.85))
                                .frame(width: 24, height: 24)
                                .background(
                                    Circle()
                                        .fill(Color.white.opacity(0.06))
                                        .overlay(Circle().stroke(Color.white.opacity(0.08), lineWidth: 0.5))
                                )
                        }
                        .buttonStyle(.plain)
                        .help(L10n.text("Settings", hy: "Կարգավորումներ", lang: config.language))
                    }
                    .fixedSize()
                }
                .padding(.top, 9)
                .padding(.horizontal, 14)

                // Temporary Toast Message
                if let message = uiState.statusMessage {
                    Text(message)
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundColor(.cyan)
                        .padding(.vertical, 1)
                        .transition(.opacity.combined(with: .scale))
                }

                Divider()
                    .background(Color.white.opacity(0.07))
                    .padding(.horizontal, 12)

                // Content Area: Cleanly switches between Search Results and Dock Grid
                if !searchManager.searchQuery.isEmpty {
                    // Search Mode
                    SearchResultsListView(
                        query: searchManager.searchQuery,
                        results: searchManager.searchResults,
                        config: config,
                        uiState: uiState,
                        onAddApp: { app in
                            addAppToDock(app: app)
                        }
                    )
                } else {
                    // Normal Dock Grid Mode
                    if displayedItems.isEmpty {
                        VStack(spacing: 8) {
                            Image(systemName: uiState.filterRunningOnly ? "app.dashed" : "tray.and.arrow.down")
                                .font(.system(size: 24))
                                .foregroundColor(.white.opacity(0.35))
                            Text(
                                uiState.filterRunningOnly
                                    ? L10n.text("No pinned apps are currently running.", hy: "Այս պահին աշխատող կցված հավելվածներ չկան:", lang: config.language)
                                    : L10n.text("Dock is empty. Drag & drop apps from Finder or search above.", hy: "Դոկը դատարկ է: Քաշեք և գցեք (Drag & Drop) հավելված Finder-ից կամ որոնեք վերևում:", lang: config.language)
                            )
                                .font(.system(size: 11))
                                .foregroundColor(.white.opacity(0.55))
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 20)
                        }
                        .frame(height: 100)
                        .frame(maxWidth: .infinity)
                        .onDrop(of: [.plainText, .text, .fileURL], delegate: DockGridDropDelegate(config: config, uiState: uiState))
                    } else {
                        ScrollView(.vertical, showsIndicators: false) {
                            LazyVGrid(columns: columns, spacing: 14) {
                                ForEach(displayedItems) { item in
                                    DockIconView(
                                        item: item,
                                        language: config.language,
                                        iconSize: config.iconSize,
                                        showRunningDot: config.showRunningDots,
                                        runningDotPosition: config.runningDotPosition,
                                        isHovered: uiState.hoveredItemId == item.id,
                                        isMarkedForDeletion: uiState.isEditMode || uiState.itemMarkedForDeletion == item.id,
                                        isDragging: uiState.draggingItemId == item.id,
                                        onTap: { handleIconTap(for: item) },
                                        onOpenSettings: onOpenSettings,
                                        onDelete: { handleIconDelete(for: item) },
                                        onHover: { hovering in handleIconHover(for: item, hovering: hovering) }
                                    )
                                    .onDrag {
                                        uiState.draggingItemId = item.id
                                        NSHapticFeedbackManager.defaultPerformer.perform(.generic, performanceTime: .now)
                                        return NSItemProvider(object: item.id.uuidString as NSString)
                                    }
                                    .onDrop(of: [.plainText, .text, .fileURL], delegate: DockItemDropDelegate(targetItem: item, config: config, uiState: uiState))
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                        }
                        .frame(maxHeight: 600)
                        .onDrop(of: [.plainText, .text, .fileURL], delegate: DockGridDropDelegate(config: config, uiState: uiState))
                    }
                }

                // Minimalist Footer
                HStack {
                    if !searchManager.searchQuery.isEmpty {
                        let count = searchManager.searchResults.count
                        let query = searchManager.searchQuery
                        Text(
                            L10n.text(
                                "\(count) \(count == 1 ? "result" : "results") for \"\(query)\"",
                                hy: "\(count) արդյունք «\(query)» համար",
                                lang: config.language
                            )
                        )
                            .font(.system(size: 9.5, weight: .medium))
                            .foregroundColor(.white.opacity(0.45))

                        Spacer()

                        Text(L10n.text("Click to pin", hy: "Սեղմեք ավելացնելու համար", lang: config.language))
                            .font(.system(size: 9, weight: .medium))
                            .foregroundColor(.cyan.opacity(0.75))
                    } else {
                        let count = displayedItems.count
                        HStack(spacing: 4) {
                            Text(
                                L10n.text(
                                    "\(count) \(count == 1 ? "app" : "apps")",
                                    hy: "\(count) հավելված",
                                    lang: config.language
                                )
                            )
                                .font(.system(size: 10, weight: .medium))
                                .foregroundColor(.white.opacity(0.45))
                        }

                        Spacer()

                        // Quick Row items adjustment buttons
                        HStack(spacing: 5) {
                            Text(L10n.text("Per row:", hy: "Տողում՝", lang: config.language))
                                .font(.system(size: 9.5))
                                .foregroundColor(.white.opacity(0.35))

                            Button(action: {
                                if config.maxAppsPerRow > 3 {
                                    config.maxAppsPerRow -= 1
                                }
                            }) {
                                Image(systemName: "minus")
                                    .font(.system(size: 8.5, weight: .bold))
                                    .foregroundColor(.white.opacity(0.6))
                                    .frame(width: 16, height: 16)
                                    .background(
                                        Circle()
                                            .fill(Color.white.opacity(0.06))
                                    )
                            }
                            .buttonStyle(.plain)
                            .disabled(config.maxAppsPerRow <= 3)

                            Text("\(config.maxAppsPerRow)")
                                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                                .foregroundColor(.white.opacity(0.75))
                                .frame(width: 14)

                            Button(action: {
                                if config.maxAppsPerRow < 16 {
                                    config.maxAppsPerRow += 1
                                }
                            }) {
                                Image(systemName: "plus")
                                    .font(.system(size: 8.5, weight: .bold))
                                    .foregroundColor(.white.opacity(0.6))
                                    .frame(width: 16, height: 16)
                                    .background(
                                        Circle()
                                            .fill(Color.white.opacity(0.06))
                                    )
                            }
                            .buttonStyle(.plain)
                            .disabled(config.maxAppsPerRow >= 16)
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 8)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .onTapGesture {
            if uiState.itemMarkedForDeletion != nil {
                withAnimation {
                    uiState.itemMarkedForDeletion = nil
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func handleIconTap(for item: DockItem) {
        if uiState.isEditMode {
            return
        }
        if DockUIState.shared.itemMarkedForDeletion != nil {
            DockUIState.shared.itemMarkedForDeletion = nil
        } else {
            NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
            item.launch()
            onLaunchApp()
        }
    }

    private func handleIconDelete(for item: DockItem) {
        NSHapticFeedbackManager.defaultPerformer.perform(.levelChange, performanceTime: .now)
        withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
            config.removeItem(id: item.id)
            if DockUIState.shared.itemMarkedForDeletion == item.id {
                DockUIState.shared.itemMarkedForDeletion = nil
            }
            DockUIState.shared.statusMessage = L10n.text(
                "Removed \"\(item.name)\" from TopDock",
                hy: "🗑️ «\(item.name)»-ը հեռացվեց դոկից",
                lang: config.language
            )
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            withAnimation { DockUIState.shared.statusMessage = nil }
        }
    }

    private func handleIconHover(for item: DockItem, hovering: Bool) {
        if !hovering && NSEvent.pressedMouseButtons == 0 && uiState.draggingItemId != nil {
            uiState.draggingItemId = nil
        }
        withAnimation(.easeOut(duration: 0.15)) {
            DockUIState.shared.hoveredItemId = hovering ? item.id : nil
        }
    }

    private func addFirstSearchResult() {
        guard let first = searchManager.searchResults.first else { return }
        addAppToDock(app: first)
    }

    private func addAppToDock(app: DiscoveredApp) {
        let isAlreadyPinned = config.items.contains {
            $0.path == app.path || (!app.bundleIdentifier.isEmpty && $0.bundleIdentifier == app.bundleIdentifier)
        }

        if isAlreadyPinned {
            withAnimation(.spring(response: 0.25)) {
                uiState.statusMessage = L10n.text(
                    "\"\(app.name)\" is already pinned",
                    hy: "ℹ️ «\(app.name)»-ն արդեն դոկում է",
                    lang: config.language
                )
                searchManager.searchQuery = ""
            }
        } else {
            let item = DockItem(
                name: app.name,
                bundleIdentifier: app.bundleIdentifier,
                path: app.path
            )
            config.addItem(item)
            NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
            withAnimation(.spring(response: 0.25)) {
                uiState.statusMessage = L10n.text(
                    "Pinned \"\(app.name)\" to TopDock",
                    hy: "✅ «\(app.name)»-ը ավելացվեց դոկում",
                    lang: config.language
                )
                searchManager.searchQuery = ""
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            withAnimation { uiState.statusMessage = nil }
        }
    }

    private func selectCustomAppFromFinder() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.application]
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.prompt = L10n.text("Pin to Dock", hy: "Կցել Դոկին", lang: config.language)
        if panel.runModal() == .OK {
            for url in panel.urls {
                config.addApplication(from: url)
            }
            NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
        }
    }

    @ViewBuilder
    private var glassStyleOverlay: some View {
        switch config.glassStyle {
        case .darkGlass:
            ZStack {
                Color.black.opacity(DarkGlass.dim)
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [Color.white.opacity(0.18), Color.white.opacity(0.05)],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        lineWidth: 0.75
                    )
            }
        case .liquidCrystal:
            ZStack {
                LinearGradient(
                    colors: [
                        Color.white.opacity(0.08),
                        Color.white.opacity(0.02),
                        Color.cyan.opacity(0.03),
                        Color.black.opacity(0.08)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.28),
                                Color.cyan.opacity(0.20),
                                Color.white.opacity(0.05)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.8
                    )
            }
        case .dynamicIsland:
            ZStack {
                Color.black.opacity(0.55)
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.14), lineWidth: 0.5)
            }
        case .visionSpatial:
            ZStack {
                LinearGradient(
                    colors: [
                        Color.white.opacity(0.12),
                        Color.white.opacity(0.01),
                        Color.black.opacity(0.15)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [Color.white.opacity(0.35), Color.white.opacity(0.08)],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        lineWidth: 0.75
                    )
            }
        case .cyberNeon:
            ZStack {
                LinearGradient(
                    colors: [
                        Color.cyan.opacity(0.06),
                        Color.clear,
                        Color.purple.opacity(0.06)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [Color.cyan.opacity(0.4), Color.purple.opacity(0.4)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.75
                    )
            }
        case .pureMica:
            ZStack {
                Color.white.opacity(0.03)
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.09), lineWidth: 0.5)
            }
        }
    }
}

// MARK: - Search Results List View
struct SearchResultsListView: View {
    let query: String
    let results: [DiscoveredApp]
    let config: DockConfig
    let uiState: DockUIState
    let onAddApp: (DiscoveredApp) -> Void

    var body: some View {
        if results.isEmpty {
            VStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 22))
                    .foregroundColor(.white.opacity(0.3))
                Text(
                    L10n.text(
                        "No app found for \"\(query)\"",
                        hy: "«\(query)» հավելված չի գտնվել",
                        lang: config.language
                    )
                )
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.white.opacity(0.55))
            }
            .frame(maxWidth: .infinity)
            .frame(height: 120)
        } else {
            ScrollView(.vertical, showsIndicators: true) {
                LazyVStack(spacing: 3) {
                    ForEach(results.prefix(25)) { app in
                        let isPinned = config.items.contains {
                            $0.path == app.path || (!app.bundleIdentifier.isEmpty && $0.bundleIdentifier == app.bundleIdentifier)
                        }
                        SearchResultRowView(
                            app: app,
                            language: config.language,
                            isPinned: isPinned,
                            isHovered: uiState.hoveredSearchPath == app.path,
                            onSelect: {
                                onAddApp(app)
                            },
                            onHover: { hovering in
                                uiState.hoveredSearchPath = hovering ? app.path : nil
                            }
                        )
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 4)
            }
            .frame(maxHeight: 280)
        }
    }
}

// MARK: - Search Result Single Row View
struct SearchResultRowView: View {
    let app: DiscoveredApp
    let language: AppLanguage
    let isPinned: Bool
    let isHovered: Bool
    let onSelect: () -> Void
    let onHover: (Bool) -> Void

    var body: some View {
        HStack(spacing: 10) {
            Image(nsImage: app.icon)
                .resizable()
                .interpolation(.high)
                .aspectRatio(contentMode: .fit)
                .frame(width: 26, height: 26)

            VStack(alignment: .leading, spacing: 1) {
                Text(app.name)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.white)
                    .lineLimit(1)

                Text(app.path)
                    .font(.system(size: 9.5))
                    .foregroundColor(.white.opacity(0.40))
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            Spacer()

            if isPinned {
                HStack(spacing: 3) {
                    Image(systemName: "checkmark")
                        .font(.system(size: 8, weight: .bold))
                    Text(L10n.text("Pinned", hy: "Կցված է", lang: language))
                        .font(.system(size: 9.5, weight: .medium))
                }
                .foregroundColor(.cyan.opacity(0.85))
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(
                    Capsule().fill(Color.cyan.opacity(0.12))
                )
            } else {
                HStack(spacing: 3) {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 11))
                    Text(L10n.text("Add", hy: "Ավելացնել", lang: language))
                        .font(.system(size: 9.5, weight: .medium))
                }
                .foregroundColor(.cyan.opacity(0.9))
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(
                    Capsule().fill(Color.cyan.opacity(0.15))
                )
            }
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(isHovered ? Color.white.opacity(0.09) : Color.clear)
        )
        .contentShape(Rectangle())
        .onTapGesture {
            onSelect()
        }
        .onHover(perform: onHover)
    }
}

// MARK: - Drag & Drop Delegate for Dock Items (Reordering & Finder Drop)
struct DockItemDropDelegate: DropDelegate {
    let targetItem: DockItem
    let config: DockConfig
    let uiState: DockUIState

    func validateDrop(info: DropInfo) -> Bool {
        return info.hasItemsConforming(to: [.plainText, .text, .fileURL]) || uiState.draggingItemId != nil
    }

    func dropEntered(info: DropInfo) {
        if let draggingId = uiState.draggingItemId {
            if draggingId != targetItem.id {
                withAnimation(.spring(response: 0.28, dampingFraction: 0.75)) {
                    config.moveItem(from: draggingId, to: targetItem.id)
                    NSHapticFeedbackManager.defaultPerformer.perform(.generic, performanceTime: .now)
                }
            }
            return
        }

        // If draggingItemId wasn't cached, retrieve from NSItemProvider
        let providers = info.itemProviders(for: [.plainText, .text])
        if let provider = providers.first {
            _ = provider.loadObject(ofClass: NSString.self) { string, _ in
                guard let uuidString = string as? String, let uuid = UUID(uuidString: uuidString) else { return }
                Task { @MainActor in
                    uiState.draggingItemId = uuid
                    if uuid != targetItem.id {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.75)) {
                            config.moveItem(from: uuid, to: targetItem.id)
                            NSHapticFeedbackManager.defaultPerformer.perform(.generic, performanceTime: .now)
                        }
                    }
                }
            }
        }
    }

    func dropUpdated(info: DropInfo) -> DropProposal? {
        return DropProposal(operation: .move)
    }

    func performDrop(info: DropInfo) -> Bool {
        uiState.draggingItemId = nil

        // Support dropping .app directly from Finder onto an item
        if info.hasItemsConforming(to: [.fileURL]) {
            let providers = info.itemProviders(for: [.fileURL])
            for provider in providers {
                _ = provider.loadObject(ofClass: URL.self) { url, _ in
                    guard let url = url, url.pathExtension == "app" else { return }
                    Task { @MainActor in
                        if config.addApplication(from: url) {
                            NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
                            withAnimation {
                                uiState.statusMessage = L10n.text(
                                    "Pinned \"\(url.deletingPathExtension().lastPathComponent)\" to TopDock",
                                    hy: "✅ «\(url.deletingPathExtension().lastPathComponent)»-ը ավելացվեց դոկում",
                                    lang: config.language
                                )
                            }
                        }
                    }
                }
            }
            return true
        }

        return true
    }
}

// MARK: - Drag & Drop Delegate for Dock Grid Background (Accepting Finder Drops)
struct DockGridDropDelegate: DropDelegate {
    let config: DockConfig
    let uiState: DockUIState

    func validateDrop(info: DropInfo) -> Bool {
        return info.hasItemsConforming(to: [.plainText, .text, .fileURL]) || uiState.draggingItemId != nil
    }

    func dropUpdated(info: DropInfo) -> DropProposal? {
        return DropProposal(operation: uiState.draggingItemId != nil ? .move : .copy)
    }

    func performDrop(info: DropInfo) -> Bool {
        uiState.draggingItemId = nil

        let providers = info.itemProviders(for: [.fileURL])
        for provider in providers {
            _ = provider.loadObject(ofClass: URL.self) { url, _ in
                guard let url = url, url.pathExtension == "app" else { return }
                Task { @MainActor in
                    if config.addApplication(from: url) {
                        NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
                        withAnimation {
                            uiState.statusMessage = L10n.text(
                                    "Pinned \"\(url.deletingPathExtension().lastPathComponent)\" to TopDock",
                                    hy: "✅ «\(url.deletingPathExtension().lastPathComponent)»-ը ավելացվեց դոկում",
                                    lang: config.language
                                )
                        }
                    }
                }
            }
        }
        return true
    }
}

// MARK: - Individual Dock App Icon View
struct DockIconView: View {
    let item: DockItem
    let language: AppLanguage
    let iconSize: CGFloat
    let showRunningDot: Bool
    let runningDotPosition: RunningDotPosition
    let isHovered: Bool
    let isMarkedForDeletion: Bool
    let isDragging: Bool
    let onTap: () -> Void
    let onOpenSettings: () -> Void
    let onDelete: () -> Void
    let onHover: (Bool) -> Void

    var body: some View {
        VStack(spacing: 3) {
            ZStack(alignment: .topTrailing) {
                ZStack(alignment: .top) {
                    // Soft ambient backlight/aura behind the icon for running apps
                    if showRunningDot && item.isRunning && runningDotPosition == .subtleGlow {
                        RoundedRectangle(cornerRadius: iconSize * 0.2238, style: .continuous)
                            .fill(Color(red: 0.18, green: 0.68, blue: 1.0).opacity(0.18))
                            .frame(width: iconSize + 6, height: iconSize + 6)
                            .blur(radius: 6)
                    }

                    Image(nsImage: item.icon)
                        .resizable()
                        .interpolation(.high)
                        .aspectRatio(contentMode: .fit)
                        .frame(width: iconSize, height: iconSize)
                        .scaleEffect(isHovered ? 1.05 : 1.0)
                        .shadow(
                            color: (showRunningDot && item.isRunning && runningDotPosition == .subtleGlow)
                                ? Color.cyan.opacity(0.28)
                                : (isHovered ? Color.cyan.opacity(0.22) : Color.black.opacity(0.20)),
                            radius: (showRunningDot && item.isRunning && runningDotPosition == .subtleGlow) ? 7 : (isHovered ? 5 : 2),
                            x: 0,
                            y: isHovered ? 2 : 1
                        )
                        .overlay(
                            Group {
                                if showRunningDot && item.isRunning && runningDotPosition == .subtleGlow {
                                    RoundedRectangle(cornerRadius: iconSize * 0.2238, style: .continuous)
                                        .stroke(Color.cyan.opacity(0.28), lineWidth: 0.65)
                                }
                            }
                        )

                    // Running indicator dot at Top-Center (if selected)
                    if showRunningDot && item.isRunning && runningDotPosition == .topCenter {
                        Circle()
                            .fill(Color.cyan)
                            .frame(width: 5, height: 5)
                            .shadow(color: .cyan.opacity(0.9), radius: 3)
                            .offset(y: -4)
                    }
                }
                .frame(width: iconSize, height: iconSize)

                // Running indicator dot at Top-Right Corner (Default, sleek status jewel)
                if showRunningDot && item.isRunning && runningDotPosition == .topRight && !isMarkedForDeletion {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [Color.cyan, Color.blue],
                                center: .center,
                                startRadius: 0,
                                endRadius: 3.5
                            )
                        )
                        .frame(width: 6.5, height: 6.5)
                        .overlay(
                            Circle()
                                .stroke(Color.white.opacity(0.9), lineWidth: 0.75)
                        )
                        .shadow(color: Color.cyan.opacity(0.9), radius: 3)
                        .offset(x: 2.5, y: -2.5)
                }

                // Delete mark badge (ջնջելու նշան) shown only in edit mode
                if isMarkedForDeletion {
                    Button(action: onDelete) {
                        ZStack {
                            Circle()
                                .fill(Color.red)
                                .frame(width: 17, height: 17)
                                .shadow(color: Color.black.opacity(0.4), radius: 2, x: 0, y: 1)

                            Image(systemName: "xmark")
                                .font(.system(size: 8.5, weight: .bold))
                                .foregroundColor(.white)
                        }
                    }
                    .buttonStyle(.plain)
                    .offset(x: 5, y: -5)
                    .transition(.scale.combined(with: .opacity))
                }
            }
            .frame(width: iconSize, height: iconSize)

            // App Name Label (Minimalist Dock Tooltip style with ample height for Armenian fonts)
            Text(item.name)
                .font(.system(size: 10.5, weight: .medium))
                .foregroundColor(isHovered ? .white : .white.opacity(0.72))
                .lineLimit(1)
                .truncationMode(.tail)
                .frame(width: iconSize + 18, height: 16)
                .background(
                    isHovered ?
                    Capsule().fill(Color.black.opacity(0.45)) :
                    Capsule().fill(Color.clear)
                )
        }
        .frame(width: iconSize + 22, height: iconSize + 28)
        .contentShape(Rectangle())
        .opacity(isDragging ? 0.35 : 1.0)
        .onTapGesture {
            onTap()
        }
        .contextMenu {
            Button(action: onTap) {
                Label(
                    L10n.text("Open \"\(item.name)\"", hy: "Բացել «\(item.name)»", lang: language),
                    systemImage: "arrow.up.forward.app"
                )
            }

            Button(action: {
                let url = URL(fileURLWithPath: item.path)
                NSWorkspace.shared.activateFileViewerSelecting([url])
            }) {
                Label(
                    L10n.text("Reveal in Finder", hy: "Ցույց տալ Finder-ում", lang: language),
                    systemImage: "folder"
                )
            }

            Divider()

            Button(action: onOpenSettings) {
                Label(
                    L10n.text("TopDock Settings...", hy: "TopDock Կարգավորումներ...", lang: language),
                    systemImage: "gearshape"
                )
            }

            Divider()

            Button(role: .destructive, action: onDelete) {
                Label(
                    L10n.text("Remove from TopDock", hy: "Հեռացնել TopDock-ից", lang: language),
                    systemImage: "trash"
                )
            }
        }
        .onHover(perform: onHover)
        .animation(.easeOut(duration: 0.15), value: isHovered)
        .animation(.spring(response: 0.25, dampingFraction: 0.8), value: isMarkedForDeletion)
    }
}
