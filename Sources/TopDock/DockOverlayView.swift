import SwiftUI
import Cocoa

public struct DockOverlayView: View {
    @ObservedObject var config: DockConfig
    @ObservedObject var searchManager: AppSearchManager
    @ObservedObject var uiState: DockUIState = .shared
    var onLaunchApp: () -> Void
    var onOpenSettings: () -> Void

    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(minimum: 50, maximum: 120), spacing: 14), count: max(1, config.maxAppsPerRow))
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
                // Top Control & Search Bar
                HStack(spacing: 10) {
                    // Logo / Title
                    HStack(spacing: 6) {
                        Image(systemName: "dock.rectangle")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [Color.cyan, Color.purple],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                        Text("TopDock")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundColor(.white.opacity(0.9))
                    }
                    .padding(.leading, 4)

                    // Quick App Search Input
                    ZStack(alignment: .leading) {
                        if searchManager.searchQuery.isEmpty {
                            Text("Որոնել հավելված ավելացնելու համար (օր. Telegram)...")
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

                    // Settings Button
                    Button(action: onOpenSettings) {
                        HStack(spacing: 4) {
                            Image(systemName: "gearshape.fill")
                                .font(.system(size: 12))
                            Text("Կարգավորումներ")
                                .font(.system(size: 11, weight: .medium))
                        }
                        .foregroundColor(.white.opacity(0.85))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(Color.white.opacity(0.1))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .stroke(Color.white.opacity(0.15), lineWidth: 0.5)
                                )
                        )
                    }
                    .buttonStyle(.plain)
                    .help("Բացել կարգավորումների պատուհանը")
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
                if config.items.isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: "tray")
                            .font(.system(size: 26))
                            .foregroundColor(.white.opacity(0.4))
                        Text("Դոկը դատարկ է: Վերևի որոնման դաշտից ավելացրեք հավելվածներ:")
                            .font(.system(size: 12))
                            .foregroundColor(.white.opacity(0.6))
                    }
                    .frame(height: 100)
                } else {
                    ScrollView(.vertical, showsIndicators: false) {
                        LazyVGrid(columns: columns, spacing: 14) {
                            ForEach(config.items) { item in
                                DockIconView(
                                    item: item,
                                    iconSize: config.iconSize,
                                    showRunningDot: config.showRunningDots,
                                    isHovered: uiState.hoveredItemId == item.id,
                                    isMarkedForDeletion: uiState.itemMarkedForDeletion == item.id,
                                    onTap: { handleIconTap(for: item) },
                                    onRightClick: { handleIconRightClick(for: item) },
                                    onDelete: { handleIconDelete(for: item) },
                                    onHover: { hovering in handleIconHover(for: item, hovering: hovering) }
                                )
                            }
                        }
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                    }
                    .frame(maxHeight: 400)
                }

                // Bottom bar info & quick adjustment
                HStack {
                    Text("\(config.items.count) հավելված • Տողում՝ \(config.maxAppsPerRow)")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(.white.opacity(0.45))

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
        if DockUIState.shared.itemMarkedForDeletion != nil {
            DockUIState.shared.itemMarkedForDeletion = nil
        } else {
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
            withAnimation(.spring(response: 0.3)) {
                uiState.statusMessage = "✅ «\(first.name)»-ը ավելացվեց դոկում"
                searchManager.searchQuery = ""
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
                withAnimation { uiState.statusMessage = nil }
            }
        }
    }
}

// MARK: - Individual Dock App Icon View
struct DockIconView: View {
    let item: DockItem
    let iconSize: CGFloat
    let showRunningDot: Bool
    let isHovered: Bool
    let isMarkedForDeletion: Bool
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
            VStack(spacing: 4) {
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
                                .offset(y: 7)
                        }
                    }
                    .frame(width: iconSize, height: iconSize)

                    // Delete mark badge (ջնջելու նշան) shown on right-click
                    if isMarkedForDeletion {
                        Button(action: onDelete) {
                            ZStack {
                                Circle()
                                    .fill(Color.red)
                                    .frame(width: 18, height: 18)
                                    .shadow(color: Color.black.opacity(0.5), radius: 2, x: 0, y: 1)

                                Image(systemName: "xmark")
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundColor(.white)
                            }
                        }
                        .buttonStyle(.plain)
                        .offset(x: 6, y: -6)
                        .transition(.scale.combined(with: .opacity))
                    }
                }

                // App Name Label (Dock Tooltip style) - fixed weight to avoid jitter
                Text(item.name)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(isHovered ? .white : .white.opacity(0.75))
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .padding(.horizontal, 4)
                    .padding(.vertical, 1)
                    .background(
                        isHovered ?
                        Capsule().fill(Color.black.opacity(0.65)) :
                        Capsule().fill(Color.clear)
                    )
            }
            .frame(width: iconSize + 22, height: iconSize + 26)
            .contentShape(Rectangle())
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
    }
}
