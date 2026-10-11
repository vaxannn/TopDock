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
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))

            // Minimalist Subtle Translucent Gradient
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.06),
                            Color.white.opacity(0.01),
                            Color.black.opacity(0.06)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

            // Minimalist Hairline Specular Border
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.20),
                            Color.white.opacity(0.06),
                            Color.white.opacity(0.03)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    lineWidth: 0.75
                )

            VStack(spacing: 8) {
                // Top Control & Search Bar
                HStack(spacing: 8) {
                    // Logo / Title (fixedSize ensures it is never squished or clipped)
                    HStack(spacing: 5) {
                        Image(systemName: "dock.rectangle")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [Color.cyan, Color.purple.opacity(0.8)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                        Text("TopDock")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundColor(.white.opacity(0.9))
                    }
                    .fixedSize()
                    .padding(.leading, 2)

                    // Running Filter Toggle Pill (shown only when not searching)
                    if searchManager.searchQuery.isEmpty {
                        Button(action: {
                            withAnimation(.easeInOut(duration: 0.18)) {
                                uiState.filterRunningOnly.toggle()
                            }
                        }) {
                            HStack(spacing: 4) {
                                Circle()
                                    .fill(runningCount > 0 ? Color.cyan : Color.white.opacity(0.3))
                                    .frame(width: 4.5, height: 4.5)
                                Text(uiState.filterRunningOnly ? "Ակտիվ (\(runningCount))" : "Բոլորը (\(config.items.count))")
                                    .font(.system(size: 10, weight: .medium))
                            }
                            .padding(.horizontal, 7)
                            .padding(.vertical, 4)
                            .background(
                                Capsule()
                                    .fill(uiState.filterRunningOnly ? Color.cyan.opacity(0.20) : Color.white.opacity(0.05))
                                    .overlay(Capsule().stroke(uiState.filterRunningOnly ? Color.cyan.opacity(0.35) : Color.white.opacity(0.08), lineWidth: 0.5))
                            )
                            .foregroundColor(.white.opacity(0.85))
                        }
                        .buttonStyle(.plain)
                        .fixedSize()
                        .help("Զտել ըստ աշխատող հավելվածների")
                    }

                    // Quick App Search Input
                    ZStack(alignment: .leading) {
                        if searchManager.searchQuery.isEmpty {
                            Text("Որոնել հավելված...")
                                .font(.system(size: 11))
                                .foregroundColor(.white.opacity(0.40))
                                .padding(.leading, 24)
                                .allowsHitTesting(false)
                        }

                        HStack(spacing: 5) {
                            Image(systemName: "magnifyingglass")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundColor(searchManager.searchQuery.isEmpty ? .white.opacity(0.50) : .cyan)

                            TextField("", text: $searchManager.searchQuery)
                                .textFieldStyle(.plain)
                                .font(.system(size: 11))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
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
                                        .font(.system(size: 11))
                                        .foregroundColor(.white.opacity(0.55))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4.5)
                        .background(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(searchManager.searchQuery.isEmpty ? Color.white.opacity(0.06) : Color.white.opacity(0.10))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .stroke(searchManager.searchQuery.isEmpty ? Color.white.opacity(0.08) : Color.cyan.opacity(0.4), lineWidth: 0.5)
                                )
                        )
                    }

                    // Top Action Buttons
                    HStack(spacing: 6) {
                        // Add Custom File From Finder Button
                        Button(action: selectCustomAppFromFinder) {
                            Image(systemName: "plus")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(.white.opacity(0.8))
                                .frame(width: 22, height: 22)
                                .background(
                                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                                        .fill(Color.white.opacity(0.06))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                                .stroke(Color.white.opacity(0.08), lineWidth: 0.5)
                                        )
                                )
                        }
                        .buttonStyle(.plain)
                        .help("Ավելացնել հավելված Finder-ից")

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
                                .font(.system(size: 10, weight: .medium))
                                .foregroundColor(uiState.isEditMode ? .cyan : .white.opacity(0.8))
                                .frame(width: 22, height: 22)
                                .background(
                                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                                        .fill(uiState.isEditMode ? Color.cyan.opacity(0.2) : Color.white.opacity(0.06))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                                .stroke(uiState.isEditMode ? Color.cyan.opacity(0.35) : Color.white.opacity(0.08), lineWidth: 0.5)
                                        )
                                )
                        }
                        .buttonStyle(.plain)
                        .help(uiState.isEditMode ? "Ավարտել կարգավորումը" : "Կարգավորման ռեժիմ")

                        // Settings Button
                        Button(action: onOpenSettings) {
                            Image(systemName: "gearshape.fill")
                                .font(.system(size: 10))
                                .foregroundColor(.white.opacity(0.8))
                                .frame(width: 22, height: 22)
                                .background(
                                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                                        .fill(Color.white.opacity(0.06))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                                .stroke(Color.white.opacity(0.08), lineWidth: 0.5)
                                        )
                                )
                        }
                        .buttonStyle(.plain)
                        .help("Կարգավորումներ")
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
                            Text(uiState.filterRunningOnly ? "Այս պահին աշխատող կցված հավելվածներ չկան:" : "Դոկը դատարկ է: Քաշեք և գցեք (Drag & Drop) հավելված Finder-ից կամ որոնեք վերևում:")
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
                            LazyVGrid(columns: columns, spacing: 12) {
                                ForEach(displayedItems) { item in
                                    DockIconView(
                                        item: item,
                                        iconSize: config.iconSize,
                                        showRunningDot: config.showRunningDots,
                                        isHovered: uiState.hoveredItemId == item.id,
                                        isMarkedForDeletion: uiState.isEditMode || uiState.itemMarkedForDeletion == item.id,
                                        isDragging: uiState.draggingItemId == item.id,
                                        onTap: { handleIconTap(for: item) },
                                        onRightClick: { handleIconRightClick(for: item) },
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
                            .padding(.vertical, 6)
                        }
                        .frame(maxHeight: 400)
                        .onDrop(of: [.plainText, .text, .fileURL], delegate: DockGridDropDelegate(config: config, uiState: uiState))
                    }
                }

                // Minimalist Footer
                HStack {
                    if !searchManager.searchQuery.isEmpty {
                        Text("\(searchManager.searchResults.count) արդյունք «\(searchManager.searchQuery)» համար")
                            .font(.system(size: 9.5, weight: .medium))
                            .foregroundColor(.white.opacity(0.45))

                        Spacer()

                        Text("Սեղմեք ավելացնելու համար")
                            .font(.system(size: 9, weight: .medium))
                            .foregroundColor(.cyan.opacity(0.75))
                    } else {
                        HStack(spacing: 4) {
                            Text("\(displayedItems.count) հավելված")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundColor(.white.opacity(0.45))
                        }

                        Spacer()

                        // Quick Row items adjustment buttons
                        HStack(spacing: 5) {
                            Text("Տողում՝")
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

    private func handleIconRightClick(for item: DockItem) {
        withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
            if DockUIState.shared.itemMarkedForDeletion == item.id {
                DockUIState.shared.itemMarkedForDeletion = nil
            } else {
                DockUIState.shared.itemMarkedForDeletion = item.id
            }
        }
    }

    private func handleIconDelete(for item: DockItem) {
        NSHapticFeedbackManager.defaultPerformer.perform(.levelChange, performanceTime: .now)
        withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
            config.removeItem(id: item.id)
            if DockUIState.shared.itemMarkedForDeletion == item.id {
                DockUIState.shared.itemMarkedForDeletion = nil
            }
            DockUIState.shared.statusMessage = "🗑️ «\(item.name)»-ը հեռացվեց դոկից"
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
                uiState.statusMessage = "ℹ️ «\(app.name)»-ն արդեն դոկում է"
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
                uiState.statusMessage = "✅ «\(app.name)»-ը ավելացվեց դոկում"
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
        panel.prompt = "Կցել Դոկին"
        if panel.runModal() == .OK {
            for url in panel.urls {
                config.addApplication(from: url)
            }
            NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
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
                Text("«\(query)» հավելված չի գտնվել")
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
                    Text("Կցված է")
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
                    Text("Ավելացնել")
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
                                uiState.statusMessage = "✅ «\(url.deletingPathExtension().lastPathComponent)»-ը ավելացվեց դոկում"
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
                            uiState.statusMessage = "✅ «\(url.deletingPathExtension().lastPathComponent)»-ը ավելացվեց դոկում"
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
    let iconSize: CGFloat
    let showRunningDot: Bool
    let isHovered: Bool
    let isMarkedForDeletion: Bool
    let isDragging: Bool
    let onTap: () -> Void
    let onRightClick: () -> Void
    let onDelete: () -> Void
    let onHover: (Bool) -> Void

    var body: some View {
        VStack(spacing: 3) {
            ZStack(alignment: .topTrailing) {
                ZStack(alignment: .bottom) {
                    Image(nsImage: item.icon)
                        .resizable()
                        .interpolation(.high)
                        .aspectRatio(contentMode: .fit)
                        .frame(width: iconSize, height: iconSize)
                        .scaleEffect(isHovered ? 1.05 : 1.0)
                        .shadow(
                            color: isHovered ? Color.cyan.opacity(0.18) : Color.black.opacity(0.20),
                            radius: isHovered ? 4 : 2,
                            x: 0,
                            y: isHovered ? 2 : 1
                        )

                    // Running indicator dot
                    if showRunningDot && item.isRunning {
                        Circle()
                            .fill(Color.cyan)
                            .frame(width: 4, height: 4)
                            .shadow(color: .cyan.opacity(0.8), radius: 1.5)
                            .offset(y: 5.5)
                    }
                }
                .frame(width: iconSize, height: iconSize)

                // Delete mark badge (ջնջելու նշան) shown on right-click or in edit mode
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

            // App Name Label (Minimalist Dock Tooltip style)
            Text(item.name)
                .font(.system(size: 10, weight: .medium))
                .foregroundColor(isHovered ? .white : .white.opacity(0.70))
                .lineLimit(1)
                .truncationMode(.tail)
                .frame(width: iconSize + 18, height: 14)
                .background(
                    isHovered ?
                    Capsule().fill(Color.black.opacity(0.45)) :
                    Capsule().fill(Color.clear)
                )
        }
        .frame(width: iconSize + 22, height: iconSize + 24)
        .contentShape(Rectangle())
        .opacity(isDragging ? 0.35 : 1.0)
        .onTapGesture {
            if isMarkedForDeletion {
                onRightClick()
            } else {
                onTap()
            }
        }
        .background(
            RightClickDetector(onRightClick: onRightClick)
        )
        .contextMenu {
            Button(role: .destructive, action: onDelete) {
                Label("Հեռացնել TopDock-ից", systemImage: "trash")
            }

            Divider()

            Button(action: onTap) {
                Label("Բացել «\(item.name)»", systemImage: "arrow.up.forward.app")
            }

            Button(action: {
                let url = URL(fileURLWithPath: item.path)
                NSWorkspace.shared.activateFileViewerSelecting([url])
            }) {
                Label("Ցույց տալ Finder-ում", systemImage: "folder")
            }
        }
        .onHover(perform: onHover)
        .animation(.easeOut(duration: 0.15), value: isHovered)
        .animation(.spring(response: 0.25, dampingFraction: 0.8), value: isMarkedForDeletion)
    }
}

// MARK: - Right Click Event Interceptor
struct RightClickDetector: NSViewRepresentable {
    var onRightClick: () -> Void

    func makeNSView(context: Context) -> NSView {
        let view = RightClickNSView()
        view.onRightClick = onRightClick
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        if let v = nsView as? RightClickNSView {
            v.onRightClick = onRightClick
        }
    }

    private class RightClickNSView: NSView {
        var onRightClick: (() -> Void)?

        override func rightMouseDown(with event: NSEvent) {
            onRightClick?()
            super.rightMouseDown(with: event)
        }

        // Return nil for normal cursor tracking and left-clicks so mouse hover is never disrupted
        override func hitTest(_ point: NSPoint) -> NSView? {
            if let event = NSApp.currentEvent, event.type == .rightMouseDown || event.type == .rightMouseUp {
                return self
            }
            return nil
        }
    }
}
