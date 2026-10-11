import SwiftUI
import Cocoa
import UniformTypeIdentifiers
import IOKit.ps

// MARK: - Live System Info Manager (Clock, Battery, Charging)
@MainActor
final class SystemInfoManager: ObservableObject {
    static let shared = SystemInfoManager()

    @Published var timeString: String = ""
    @Published var batteryPercentage: Int? = nil
    @Published var isCharging: Bool = false

    private var timer: Timer?

    private init() {
        updateTime()
        updateBattery()

        timer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.updateTime()
                self?.updateBattery()
            }
        }
    }

    func updateTime() {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        timeString = formatter.string(from: Date())
    }

    func updateBattery() {
        guard let snapshot = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let sources = IOPSCopyPowerSourcesList(snapshot)?.takeRetainedValue() as? [CFTypeRef] else {
            batteryPercentage = nil
            return
        }
        for source in sources {
            guard let desc = IOPSGetPowerSourceDescription(snapshot, source)?.takeUnretainedValue() as? [String: Any],
                  let capacity = desc[kIOPSCurrentCapacityKey] as? Int else { continue }
            batteryPercentage = capacity
            isCharging = (desc[kIOPSIsChargingKey] as? Bool) ?? false
            return
        }
        batteryPercentage = nil
    }
}

// MARK: - Main Dock Overlay View
public struct DockOverlayView: View {
    @ObservedObject var config: DockConfig
    @ObservedObject var searchManager: AppSearchManager
    @ObservedObject var uiState: DockUIState = .shared
    @ObservedObject var systemInfo: SystemInfoManager = .shared

    var onLaunchApp: () -> Void
    var onOpenSettings: () -> Void

    // Fixed column width completely eliminates grid width recalculation jitter
    private var columns: [GridItem] {
        let itemWidth: CGFloat = config.iconSize + 22
        return Array(repeating: GridItem(.fixed(itemWidth), spacing: 12), count: max(1, config.maxAppsPerRow))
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
            // Liquid Frosted Glass Base
            VisualEffectView(material: config.glassStyle.nsMaterial, blendingMode: .behindWindow)
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))

            // Glossy Liquid Reflection Overlay
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.18),
                            Color.white.opacity(0.04),
                            Color.black.opacity(0.15)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

            // Specular Border Stroke
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.35),
                            Color.white.opacity(0.10),
                            Color.black.opacity(0.20)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    lineWidth: 1
                )

            VStack(spacing: 12) {
                // Top Control, Status & Search Bar
                HStack(spacing: 8) {
                    // Logo / Title
                    HStack(spacing: 5) {
                        Image(systemName: "dock.rectangle")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [Color.cyan, Color.purple],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                        Text("TopDock")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundColor(.white.opacity(0.95))
                    }
                    .padding(.leading, 2)

                    // Live Status Pill (Time & Battery)
                    HStack(spacing: 6) {
                        if !systemInfo.timeString.isEmpty {
                            Text(systemInfo.timeString)
                                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                                .foregroundColor(.white.opacity(0.8))
                        }

                        if let battery = systemInfo.batteryPercentage {
                            HStack(spacing: 2) {
                                Image(systemName: systemInfo.isCharging ? "bolt.batteryblock.fill" : (battery > 20 ? "battery.100" : "battery.25"))
                                    .font(.system(size: 9))
                                    .foregroundColor(systemInfo.isCharging ? .green : (battery > 20 ? .white.opacity(0.7) : .red))
                                Text("\(battery)%")
                                    .font(.system(size: 9, weight: .medium))
                                    .foregroundColor(.white.opacity(0.7))
                            }
                        }
                    }
                    .padding(.horizontal, 7)
                    .padding(.vertical, 4)
                    .background(
                        Capsule()
                            .fill(Color.white.opacity(0.08))
                            .overlay(Capsule().stroke(Color.white.opacity(0.1), lineWidth: 0.5))
                    )

                    // Running Filter Toggle Pill
                    Button(action: {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            uiState.filterRunningOnly.toggle()
                        }
                    }) {
                        HStack(spacing: 4) {
                            Circle()
                                .fill(runningCount > 0 ? Color.cyan : Color.gray)
                                .frame(width: 5, height: 5)
                            Text(uiState.filterRunningOnly ? "Ակտիվ (\(runningCount))" : "Բոլորը (\(config.items.count))")
                                .font(.system(size: 10, weight: .medium))
                        }
                        .padding(.horizontal, 7)
                        .padding(.vertical, 4)
                        .background(
                            Capsule()
                                .fill(uiState.filterRunningOnly ? Color.cyan.opacity(0.25) : Color.white.opacity(0.07))
                                .overlay(Capsule().stroke(uiState.filterRunningOnly ? Color.cyan.opacity(0.4) : Color.white.opacity(0.1), lineWidth: 0.5))
                        )
                        .foregroundColor(.white.opacity(0.9))
                    }
                    .buttonStyle(.plain)
                    .help("Զտել ըստ աշխատող հավելվածների")

                    // Quick App Search Input
                    ZStack(alignment: .leading) {
                        if searchManager.searchQuery.isEmpty {
                            Text("Որոնել (օր. Telegram, Safari)...")
                                .font(.system(size: 11))
                                .foregroundColor(.white.opacity(0.45))
                                .padding(.leading, 26)
                                .allowsHitTesting(false)
                        }

                        HStack(spacing: 6) {
                            Image(systemName: "magnifyingglass")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundColor(.white.opacity(0.55))

                            TextField("", text: $searchManager.searchQuery)
                                .textFieldStyle(.plain)
                                .font(.system(size: 12))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .onSubmit {
                                    addFirstSearchResult()
                                }

                            if !searchManager.searchQuery.isEmpty {
                                Button(action: { searchManager.searchQuery = "" }) {
                                    Image(systemName: "xmark.circle.fill")
                                        .font(.system(size: 11))
                                        .foregroundColor(.white.opacity(0.6))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .background(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(Color.black.opacity(0.25))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .stroke(Color.white.opacity(0.12), lineWidth: 0.8)
                                )
                        )
                    }

                    // Add Custom File From Finder Button
                    Button(action: selectCustomAppFromFinder) {
                        Image(systemName: "plus")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(.white.opacity(0.85))
                            .frame(width: 24, height: 24)
                            .background(
                                RoundedRectangle(cornerRadius: 7, style: .continuous)
                                    .fill(Color.white.opacity(0.1))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                                            .stroke(Color.white.opacity(0.15), lineWidth: 0.5)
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
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(uiState.isEditMode ? .cyan : .white.opacity(0.85))
                            .frame(width: 24, height: 24)
                            .background(
                                RoundedRectangle(cornerRadius: 7, style: .continuous)
                                    .fill(uiState.isEditMode ? Color.cyan.opacity(0.25) : Color.white.opacity(0.1))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                                            .stroke(uiState.isEditMode ? Color.cyan.opacity(0.4) : Color.white.opacity(0.15), lineWidth: 0.5)
                                    )
                            )
                    }
                    .buttonStyle(.plain)
                    .help(uiState.isEditMode ? "Ավարտել կարգավորումը" : "Կարգավորման ռեժիմ (ջնջել կամ drag-drop անել)")

                    // Settings Button
                    Button(action: onOpenSettings) {
                        Image(systemName: "gearshape.fill")
                            .font(.system(size: 11))
                            .foregroundColor(.white.opacity(0.85))
                            .frame(width: 24, height: 24)
                            .background(
                                RoundedRectangle(cornerRadius: 7, style: .continuous)
                                    .fill(Color.white.opacity(0.1))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                                            .stroke(Color.white.opacity(0.15), lineWidth: 0.5)
                                    )
                            )
                    }
                    .buttonStyle(.plain)
                    .help("Բացել կարգավորումները")
                }
                .padding(.top, 10)
                .padding(.horizontal, 14)

                // Search Results Dropdown Overlay (if user is searching)
                if !searchManager.searchQuery.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("Գտնված հավելվածներ (սեղմեք դոկում ավելացնելու համար)")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundColor(.cyan.opacity(0.9))
                            Spacer()
                            Text("\(searchManager.searchResults.count) արդյունք")
                                .font(.system(size: 10))
                                .foregroundColor(.white.opacity(0.5))
                        }
                        .padding(.horizontal, 4)

                        if searchManager.searchResults.isEmpty {
                            HStack {
                                Spacer()
                                Text("Հավելված չի գտնվել")
                                    .font(.system(size: 11))
                                    .foregroundColor(.white.opacity(0.4))
                                    .padding(.vertical, 8)
                                Spacer()
                            }
                        } else {
                            ScrollView(.vertical, showsIndicators: true) {
                                LazyVStack(spacing: 4) {
                                    ForEach(searchManager.searchResults.prefix(10)) { app in
                                        Button(action: {
                                            let item = DockItem(
                                                name: app.name,
                                                bundleIdentifier: app.bundleIdentifier,
                                                path: app.path
                                            )
                                            config.addItem(item)
                                            NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
                                            withAnimation(.spring(response: 0.3)) {
                                                uiState.statusMessage = "✅ «\(app.name)»-ը ավելացվեց դոկում"
                                                searchManager.searchQuery = ""
                                            }
                                            DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
                                                withAnimation { uiState.statusMessage = nil }
                                            }
                                        }) {
                                            HStack(spacing: 10) {
                                                Image(nsImage: app.icon)
                                                    .resizable()
                                                    .aspectRatio(contentMode: .fit)
                                                    .frame(width: 26, height: 26)

                                                VStack(alignment: .leading, spacing: 1) {
                                                    Text(app.name)
                                                        .font(.system(size: 12, weight: .medium))
                                                        .foregroundColor(.white)
                                                    Text(app.path)
                                                        .font(.system(size: 9))
                                                        .foregroundColor(.white.opacity(0.45))
                                                        .lineLimit(1)
                                                }

                                                Spacer()

                                                Image(systemName: "plus.circle.fill")
                                                    .font(.system(size: 14))
                                                    .foregroundColor(.cyan)
                                            }
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 6)
                                            .background(
                                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                                    .fill(Color.white.opacity(0.08))
                                            )
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                                .padding(.vertical, 2)
                            }
                            .frame(maxHeight: 160)
                        }
                    }
                    .padding(10)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(Color.black.opacity(0.45))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .stroke(Color.white.opacity(0.12), lineWidth: 0.8)
                            )
                    )
                    .padding(.horizontal, 14)
                }

                // Temporary Toast Message
                if let message = uiState.statusMessage {
                    Text(message)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(.cyan)
                        .padding(.vertical, 2)
                        .transition(.opacity.combined(with: .scale))
                }

                Divider()
                    .background(Color.white.opacity(0.12))
                    .padding(.horizontal, 12)

                // The Applications Grid
                if displayedItems.isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: uiState.filterRunningOnly ? "app.dashed" : "tray.and.arrow.down")
                            .font(.system(size: 26))
                            .foregroundColor(.white.opacity(0.4))
                        Text(uiState.filterRunningOnly ? "Այս պահին աշխատող կցված հավելվածներ չկան:" : "Դոկը դատարկ է: Քաշեք և գցեք (Drag & Drop) հավելված Finder-ից կամ որոնեք վերևում:")
                            .font(.system(size: 12))
                            .foregroundColor(.white.opacity(0.6))
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 20)
                    }
                    .frame(height: 110)
                    .frame(maxWidth: .infinity)
                    .onDrop(of: [.fileURL], delegate: DockGridDropDelegate(config: config, uiState: uiState))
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
                                .onDrop(of: [.text, .fileURL], delegate: DockItemDropDelegate(targetItem: item, config: config, uiState: uiState))
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                    }
                    .frame(maxHeight: 400)
                    .onDrop(of: [.fileURL], delegate: DockGridDropDelegate(config: config, uiState: uiState))
                }

                // Bottom bar info, drag-drop hint & quick adjustment
                HStack {
                    HStack(spacing: 4) {
                        Text("\(displayedItems.count) հավելված")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundColor(.white.opacity(0.6))

                        Text("•")
                            .foregroundColor(.white.opacity(0.3))

                        Text("Քաշեք մկնիկով տեղափոխելու համար")
                            .font(.system(size: 9))
                            .foregroundColor(.white.opacity(0.4))
                    }

                    Spacer()

                    // Quick Row items adjustment buttons
                    HStack(spacing: 4) {
                        Text("Տողի չափ՝")
                            .font(.system(size: 10))
                            .foregroundColor(.white.opacity(0.4))

                        Button(action: {
                            if config.maxAppsPerRow > 3 {
                                config.maxAppsPerRow -= 1
                            }
                        }) {
                            Image(systemName: "minus.square.fill")
                                .font(.system(size: 12))
                                .foregroundColor(.white.opacity(0.6))
                        }
                        .buttonStyle(.plain)
                        .disabled(config.maxAppsPerRow <= 3)

                        Text("\(config.maxAppsPerRow)")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.white.opacity(0.8))
                            .frame(width: 14)

                        Button(action: {
                            if config.maxAppsPerRow < 16 {
                                config.maxAppsPerRow += 1
                            }
                        }) {
                            Image(systemName: "plus.square.fill")
                                .font(.system(size: 12))
                                .foregroundColor(.white.opacity(0.6))
                        }
                        .buttonStyle(.plain)
                        .disabled(config.maxAppsPerRow >= 16)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 10)
            }
        }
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
            // In edit mode, clicking cancels or does nothing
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
        withAnimation(.easeOut(duration: 0.15)) {
            DockUIState.shared.hoveredItemId = hovering ? item.id : nil
        }
    }

    private func addFirstSearchResult() {
        if let first = searchManager.searchResults.first {
            let item = DockItem(
                name: first.name,
                bundleIdentifier: first.bundleIdentifier,
                path: first.path
            )
            config.addItem(item)
            NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
            withAnimation(.spring(response: 0.3)) {
                uiState.statusMessage = "✅ «\(first.name)»-ը ավելացվեց դոկում"
                searchManager.searchQuery = ""
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
                withAnimation { uiState.statusMessage = nil }
            }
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

// MARK: - Drag & Drop Delegate for Dock Items (Reordering & Finder Drop)
struct DockItemDropDelegate: DropDelegate {
    let targetItem: DockItem
    let config: DockConfig
    let uiState: DockUIState

    func validateDrop(info: DropInfo) -> Bool {
        return info.hasItemsConforming(to: [.text, .fileURL])
    }

    func dropEntered(info: DropInfo) {
        guard let draggingId = uiState.draggingItemId, draggingId != targetItem.id else { return }
        withAnimation(.spring(response: 0.28, dampingFraction: 0.75)) {
            config.moveItem(from: draggingId, to: targetItem.id)
            NSHapticFeedbackManager.defaultPerformer.perform(.generic, performanceTime: .now)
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
        return info.hasItemsConforming(to: [.fileURL])
    }

    func dropUpdated(info: DropInfo) -> DropProposal? {
        return DropProposal(operation: .copy)
    }

    func performDrop(info: DropInfo) -> Bool {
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
        Button(action: {
            if isMarkedForDeletion {
                onRightClick()
            } else {
                onTap()
            }
        }) {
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
                                color: isHovered ? Color.cyan.opacity(0.18) : Color.black.opacity(0.25),
                                radius: isHovered ? 4 : 2,
                                x: 0,
                                y: isHovered ? 2 : 1
                            )

                        // Running indicator dot
                        if showRunningDot && item.isRunning {
                            Circle()
                                .fill(Color.cyan)
                                .frame(width: 4.5, height: 4.5)
                                .shadow(color: .cyan.opacity(0.8), radius: 1.5)
                                .offset(y: 6.5)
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

                // App Name Label (Dock Tooltip style) - fixed frame and font to prevent jitter
                Text(item.name)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(isHovered ? .white : .white.opacity(0.75))
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .frame(width: iconSize + 18, height: 14)
                    .background(
                        isHovered ?
                        Capsule().fill(Color.black.opacity(0.65)) :
                        Capsule().fill(Color.clear)
                    )
            }
            .frame(width: iconSize + 22, height: iconSize + 24)
            .contentShape(Rectangle())
            .opacity(isDragging ? 0.35 : 1.0)
        }
        .buttonStyle(.plain)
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
