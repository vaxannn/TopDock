import SwiftUI
import Cocoa

// MARK: - Main Settings View (Concept 3: Ultra-Pill Minimal)
public struct SettingsView: View {
    @ObservedObject var config: DockConfig
    @ObservedObject var searchManager: AppSearchManager
    @ObservedObject var uiState: SettingsUIState = .shared

    public init(config: DockConfig = .shared, searchManager: AppSearchManager = .shared, uiState: SettingsUIState = .shared) {
        self.config = config
        self.searchManager = searchManager
        self.uiState = uiState
    }

    public var body: some View {
        ZStack {
            // Ultra-Transparent Frosted Glass Blur Base
            VisualEffectView(material: .hudWindow, blendingMode: .behindWindow)

            // Minimalist Subtle Translucent Gradient
            LinearGradient(
                colors: [
                    Color.white.opacity(0.06),
                    Color.white.opacity(0.01),
                    Color.black.opacity(0.18)
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            // Minimalist Hairline Specular Border
            RoundedRectangle(cornerRadius: 22, style: .continuous)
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

            HStack(spacing: 0) {
                // Left Navigation Rail
                VStack(alignment: .leading, spacing: 5) {
                    // Traffic lights area spacing
                    Color.clear
                        .frame(height: 42)

                    // Navigation Tabs (Rounded Rectangles matching Dock)
                    ForEach(SettingsTab.allCases) { tab in
                        Button(action: {
                            withAnimation(.spring(response: 0.22, dampingFraction: 0.8)) {
                                uiState.selectedTab = tab
                            }
                        }) {
                            HStack(spacing: 10) {
                                Image(systemName: tab.systemIcon)
                                    .font(.system(size: 12.5, weight: .medium))
                                    .foregroundColor(uiState.selectedTab == tab ? .cyan : .white.opacity(0.65))
                                    .frame(width: 18)

                                Text(tab.rawValue)
                                    .font(.system(size: 12, weight: uiState.selectedTab == tab ? .semibold : .medium))
                                    .foregroundColor(uiState.selectedTab == tab ? .white : .white.opacity(0.75))

                                Spacer()
                            }
                            .padding(.horizontal, 11)
                            .padding(.vertical, 7)
                            .background(
                                RoundedRectangle(cornerRadius: 9, style: .continuous)
                                    .fill(
                                        uiState.selectedTab == tab
                                            ? LinearGradient(
                                                colors: [Color.cyan.opacity(0.22), Color.blue.opacity(0.12)],
                                                startPoint: .leading,
                                                endPoint: .trailing
                                            )
                                            : LinearGradient(colors: [Color.white.opacity(0.03), Color.white.opacity(0.01)], startPoint: .top, endPoint: .bottom)
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                                            .stroke(
                                                uiState.selectedTab == tab ? Color.cyan.opacity(0.38) : Color.white.opacity(0.04),
                                                lineWidth: 0.5
                                            )
                                    )
                            )
                        }
                        .buttonStyle(.plain)
                    }

                    Spacer()

                    // Subtle Brand footer
                    HStack(spacing: 5) {
                        Image(systemName: "dock.rectangle")
                            .scaleEffect(y: -1)
                            .font(.system(size: 9))
                            .foregroundColor(.cyan.opacity(0.7))
                        Text("TopDock v1.0")
                            .font(.system(size: 9.5, weight: .medium))
                            .foregroundColor(.white.opacity(0.35))
                    }
                    .padding(.leading, 12)
                    .padding(.bottom, 16)
                }
                .frame(width: 195)
                .padding(.horizontal, 10)
                .background(Color.black.opacity(0.12))

                // Vertical Hairline Divider
                Rectangle()
                    .fill(Color.white.opacity(0.06))
                    .frame(width: 0.75)

                // Right Detail Content Pane
                VStack(spacing: 0) {
                    // Window Top Space
                    Color.clear
                        .frame(height: 36)

                    Group {
                        switch uiState.selectedTab {
                        case .pinnedApps:
                            PinnedAppsSettingsView(config: config, searchManager: searchManager, uiState: uiState)
                        case .appearance:
                            AppearanceSettingsView(config: config)
                        case .behavior:
                            BehaviorSettingsView(config: config)
                        case .about:
                            AboutSettingsView()
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 20)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .ignoresSafeArea()
        .frame(minWidth: 740, idealWidth: 780, minHeight: 520, idealHeight: 540)
    }
}

// MARK: - 1. Pinned Apps Management View (Concept 3)
struct PinnedAppsSettingsView: View {
    @ObservedObject var config: DockConfig
    @ObservedObject var searchManager: AppSearchManager
    @ObservedObject var uiState: SettingsUIState

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Header
            VStack(alignment: .leading, spacing: 3) {
                Text("Դոկի հավելվածների կառավարում")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                Text("Կարող եք ավելացնել կամ հեռացնել շորթքաթները (սրանով macOS-ից հավելվածը չի ջնջվում, այլ միայն հանվում է TopDock-ից):")
                    .font(.system(size: 11))
                    .foregroundColor(.white.opacity(0.55))
            }

            // Quick Search Add Box & Finder Button (Rounded Rectangles matching Dock)
            HStack(spacing: 8) {
                // Search Box
                HStack(spacing: 7) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 11))
                        .foregroundColor(uiState.newAppSearchText.isEmpty ? .white.opacity(0.4) : .cyan)

                    TextField("Փնտրել և ավելացնել հավելված (օրինակ՝ Telegram, Safari, Chrome)...", text: $uiState.newAppSearchText)
                        .textFieldStyle(.plain)
                        .font(.system(size: 11.5))
                        .foregroundColor(.white)
                        .onSubmit {
                            let matches = searchManager.searchApps(matching: uiState.newAppSearchText)
                            if let first = matches.first {
                                config.addItem(DockItem(name: first.name, bundleIdentifier: first.bundleIdentifier, path: first.path))
                                uiState.newAppSearchText = ""
                            }
                        }

                    if !uiState.newAppSearchText.isEmpty {
                        Button(action: { uiState.newAppSearchText = "" }) {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 11))
                                .foregroundColor(.white.opacity(0.5))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(Color.white.opacity(0.06))
                        .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).stroke(Color.white.opacity(0.08), lineWidth: 0.5))
                )

                // Select File From Finder Button
                Button(action: selectCustomAppFromFinder) {
                    HStack(spacing: 6) {
                        Image(systemName: "folder.badge.plus")
                            .font(.system(size: 11.5))
                        Text("Ընտրել ֆայլ...")
                            .font(.system(size: 11, weight: .medium))
                    }
                    .padding(.horizontal, 13)
                    .padding(.vertical, 7)
                    .background(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .fill(Color.white.opacity(0.08))
                            .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).stroke(Color.white.opacity(0.12), lineWidth: 0.5))
                    )
                    .foregroundColor(.white.opacity(0.9))
                }
                .buttonStyle(.plain)
                .help("Ավելացնել ցանկացած ֆայլ Finder-ից")
            }

            // Search Results Dropdown in Settings
            if !uiState.newAppSearchText.isEmpty {
                let filtered = searchManager.searchApps(matching: uiState.newAppSearchText)

                if !filtered.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Որոնման արդյունքներ (սեղմեք + ավելացնելու համար)՝")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundColor(.cyan)

                        ScrollView {
                            LazyVStack(spacing: 4) {
                                ForEach(filtered.prefix(6)) { app in
                                    HStack(spacing: 10) {
                                        Image(nsImage: app.icon)
                                            .resizable()
                                            .aspectRatio(contentMode: .fit)
                                            .frame(width: 24, height: 24)
                                            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))

                                        VStack(alignment: .leading, spacing: 1) {
                                            Text(app.name)
                                                .font(.system(size: 11.5, weight: .medium))
                                                .foregroundColor(.white)
                                            Text(app.path)
                                                .font(.system(size: 9.5))
                                                .foregroundColor(.white.opacity(0.45))
                                                .lineLimit(1)
                                        }

                                        Spacer()

                                        Button(action: {
                                            config.addItem(DockItem(name: app.name, bundleIdentifier: app.bundleIdentifier, path: app.path))
                                            uiState.newAppSearchText = ""
                                        }) {
                                            Image(systemName: "plus")
                                                .font(.system(size: 9.5, weight: .bold))
                                                .frame(width: 22, height: 22)
                                                .background(Circle().fill(Color.cyan.opacity(0.25)))
                                                .overlay(Circle().stroke(Color.cyan.opacity(0.5), lineWidth: 0.5))
                                                .foregroundColor(.cyan)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(
                                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                                            .fill(Color.white.opacity(0.04))
                                    )
                                }
                            }
                        }
                        .frame(maxHeight: 130)
                    }
                    .padding(8)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(Color.black.opacity(0.25))
                            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Color.white.opacity(0.06), lineWidth: 0.5))
                    )
                }
            }

            // List of Current Pinned Items Header
            HStack {
                Text("Ընթացիկ կցված հավելվածներ (\(config.items.count))")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundColor(.white.opacity(0.9))

                Spacer()

                Button("Վերականգնել ստանդարտները") {
                    config.items = [
                        DockItem(name: "Finder", bundleIdentifier: "com.apple.finder", path: "/System/Library/CoreServices/Finder.app"),
                        DockItem(name: "Safari", bundleIdentifier: "com.apple.Safari", path: "/Applications/Safari.app"),
                        DockItem(name: "Messages", bundleIdentifier: "com.apple.MobileSMS", path: "/System/Applications/Messages.app"),
                        DockItem(name: "Terminal", bundleIdentifier: "com.apple.Terminal", path: "/System/Applications/Utilities/Terminal.app"),
                        DockItem(name: "System Settings", bundleIdentifier: "com.apple.systempreferences", path: "/System/Applications/System Settings.app")
                    ]
                }
                .font(.system(size: 11, weight: .medium))
                .buttonStyle(.plain)
                .foregroundColor(.cyan)
            }

            // Pinned Apps List (Floating Frosted Cards)
            if config.items.isEmpty {
                VStack(spacing: 8) {
                    Spacer()
                    Image(systemName: "square.dashed")
                        .font(.system(size: 32))
                        .foregroundColor(.white.opacity(0.3))
                    Text("Ոչ մի հավելված կցված չէ:")
                        .font(.system(size: 11.5))
                        .foregroundColor(.white.opacity(0.5))
                    Spacer()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView(.vertical, showsIndicators: false) {
                    LazyVStack(spacing: 6) {
                        ForEach(Array(config.items.enumerated()), id: \.element.id) { index, item in
                            HStack(spacing: 12) {
                                // App Icon
                                Image(nsImage: item.icon)
                                    .resizable()
                                    .aspectRatio(contentMode: .fit)
                                    .frame(width: 34, height: 34)
                                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                    .shadow(color: .black.opacity(0.3), radius: 3, y: 2)

                                // App Name & Path
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(item.name)
                                        .font(.system(size: 12.5, weight: .semibold))
                                        .foregroundColor(.white)
                                    Text(item.path)
                                        .font(.system(size: 10))
                                        .foregroundColor(.white.opacity(0.45))
                                        .lineLimit(1)
                                }

                                Spacer()

                                // Move Up Button
                                Button(action: {
                                    if index > 0 {
                                        config.items.swapAt(index, index - 1)
                                    }
                                }) {
                                    Image(systemName: "arrow.up")
                                        .font(.system(size: 10, weight: .medium))
                                        .foregroundColor(.white.opacity(index == 0 ? 0.2 : 0.75))
                                        .frame(width: 24, height: 24)
                                        .background(Circle().fill(Color.white.opacity(0.05)))
                                }
                                .buttonStyle(.plain)
                                .disabled(index == 0)
                                .help("Տեղափոխել առաջ")

                                // Move Down Button
                                Button(action: {
                                    if index < config.items.count - 1 {
                                        config.items.swapAt(index, index + 1)
                                    }
                                }) {
                                    Image(systemName: "arrow.down")
                                        .font(.system(size: 10, weight: .medium))
                                        .foregroundColor(.white.opacity(index == config.items.count - 1 ? 0.2 : 0.75))
                                        .frame(width: 24, height: 24)
                                        .background(Circle().fill(Color.white.opacity(0.05)))
                                }
                                .buttonStyle(.plain)
                                .disabled(index == config.items.count - 1)
                                .help("Տեղափոխել հետ")

                                // Remove Shortcut Button
                                Button(action: {
                                    withAnimation(.easeOut(duration: 0.15)) {
                                        config.removeItem(id: item.id)
                                    }
                                }) {
                                    Image(systemName: "trash")
                                        .font(.system(size: 11))
                                        .foregroundColor(Color.red.opacity(0.85))
                                        .frame(width: 24, height: 24)
                                        .background(Circle().fill(Color.red.opacity(0.10)))
                                }
                                .buttonStyle(.plain)
                                .help("Հեռացնել շորթքաթը TopDock-ից")
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(
                                RoundedRectangle(cornerRadius: 11, style: .continuous)
                                    .fill(Color.white.opacity(0.04))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                                            .stroke(Color.white.opacity(0.06), lineWidth: 0.5)
                                    )
                            )
                        }
                    }
                }
                .frame(maxHeight: .infinity)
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
                let name = url.deletingPathExtension().lastPathComponent
                let bundle = Bundle(url: url)
                let bundleId = bundle?.bundleIdentifier ?? ""
                config.addItem(DockItem(name: name, bundleIdentifier: bundleId, path: url.path))
            }
        }
    }
}

// MARK: - 2. Appearance & Dimensions View (Concept 3)
struct AppearanceSettingsView: View {
    @ObservedObject var config: DockConfig

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                // Header
                VStack(alignment: .leading, spacing: 3) {
                    Text("Արտաքին տեսք և չափսեր")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    Text("Կարգավորեք դոկի լայնությունը, իկոնների մեծությունը և տողերի բաշխումը:")
                        .font(.system(size: 11))
                        .foregroundColor(.white.opacity(0.55))
                }

                // Max Apps Per Row Card
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: "rectangle.split.3x1")
                            .font(.system(size: 11))
                            .foregroundColor(.cyan)
                        Text("Մաքսիմում հավելվածներ մեկ շարքում՝")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.white)
                        Spacer()
                        Text("\(config.maxAppsPerRow) հատ")
                            .font(.system(size: 12, weight: .semibold, design: .monospaced))
                            .foregroundColor(.cyan)
                    }

                    Slider(
                        value: Binding(
                            get: { Double(config.maxAppsPerRow) },
                            set: { config.maxAppsPerRow = Int($0) }
                        ),
                        in: 3...16,
                        step: 1
                    )
                    .tint(.cyan)

                    Text("Երբ հավելվածների քանակը գերազանցի այս թիվը, դոկը ավտոմատ կավելացնի հաջորդ տողը:")
                        .font(.system(size: 10))
                        .foregroundColor(.white.opacity(0.4))
                }
                .padding(14)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color.white.opacity(0.04))
                        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Color.white.opacity(0.06), lineWidth: 0.5))
                )

                // Dock Width & Scaling Card
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Image(systemName: "arrow.left.and.right.square")
                            .font(.system(size: 11))
                            .foregroundColor(.cyan)
                        Text("Դոկի լայնության ռեժիմ՝")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.white)
                    }

                    Picker("", selection: $config.widthMode) {
                        ForEach(DockWidthMode.allCases, id: \.self) { mode in
                            Text(mode.rawValue).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)

                    HStack {
                        Text("Պատվիրված լայնություն՝")
                            .font(.system(size: 11.5))
                            .foregroundColor(.white.opacity(0.7))
                        Spacer()
                        Text("\(Int(config.customWidth)) px")
                            .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                            .foregroundColor(.cyan)
                    }

                    Slider(value: $config.customWidth, in: 420...1400, step: 20)
                        .tint(.cyan)
                }
                .padding(14)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color.white.opacity(0.04))
                        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Color.white.opacity(0.06), lineWidth: 0.5))
                )

                // Icon Size Card
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: "square.resize")
                            .font(.system(size: 11))
                            .foregroundColor(.cyan)
                        Text("Իկոնի չափս՝")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.white)
                        Spacer()
                        Text("\(Int(config.iconSize)) x \(Int(config.iconSize)) px")
                            .font(.system(size: 12, weight: .semibold, design: .monospaced))
                            .foregroundColor(.cyan)
                    }

                    Slider(value: $config.iconSize, in: 36...84, step: 2)
                        .tint(.cyan)

                    HStack {
                        Text("Փոքր (36px)").font(.system(size: 9.5)).foregroundColor(.white.opacity(0.35))
                        Spacer()
                        Text("Ստանդարտ (54px)").font(.system(size: 9.5)).foregroundColor(.white.opacity(0.35))
                        Spacer()
                        Text("Մեծ (84px)").font(.system(size: 9.5)).foregroundColor(.white.opacity(0.35))
                    }
                }
                .padding(14)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color.white.opacity(0.04))
                        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Color.white.opacity(0.06), lineWidth: 0.5))
                )

                // Glass Blur Material Card (5 Styles)
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: "sparkles")
                            .font(.system(size: 11))
                            .foregroundColor(.cyan)
                        Text("Դիզայնի Ոճ (Liquid Glass Էֆեկտ)՝")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.white)
                        Spacer()
                        Picker("", selection: $config.glassStyle) {
                            ForEach(GlassMaterialStyle.allCases, id: \.self) { style in
                                Text(style.rawValue).tag(style)
                            }
                        }
                        .pickerStyle(.menu)
                    }

                    Text("Ընտրեք 5 գերժամանակակից, ուժեղ blure եղած և կոմպակտ դիզայններից մեկը:")
                        .font(.system(size: 10))
                        .foregroundColor(.white.opacity(0.4))
                }
                .padding(14)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color.white.opacity(0.04))
                        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Color.white.opacity(0.06), lineWidth: 0.5))
                )
            }
        }
    }
}

// MARK: - 3. Behavior View (Concept 3)
struct BehaviorSettingsView: View {
    @ObservedObject var config: DockConfig

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header
            VStack(alignment: .leading, spacing: 3) {
                Text("Ծրագրի վարքագիծ")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                Text("Կառավարեք ինտերակտիվությունը և ֆունկցիաները:")
                    .font(.system(size: 11))
                    .foregroundColor(.white.opacity(0.55))
            }

            // Automation Card
            VStack(alignment: .leading, spacing: 12) {
                Toggle("Ավտոմատ փակել դոկը հավելվածը բացելուց հետո", isOn: $config.autoHideOnLaunch)
                    .toggleStyle(SwitchToggleStyle(tint: .cyan))
                    .font(.system(size: 12))
                    .foregroundColor(.white)

                Divider().background(Color.white.opacity(0.06))

                Toggle("Ցույց տալ ակտիվ/աշխատող հավելվածների լուսավոր կետիկները", isOn: $config.showRunningDots)
                    .toggleStyle(SwitchToggleStyle(tint: .cyan))
                    .font(.system(size: 12))
                    .foregroundColor(.white)

                if config.showRunningDots {
                    HStack {
                        Text("Կետիկի դիրքը (տակը չէ, վերևում/անկյունում)՝")
                            .font(.system(size: 11.5))
                            .foregroundColor(.white.opacity(0.7))
                        Spacer()
                        Picker("", selection: $config.runningDotPosition) {
                            ForEach(RunningDotPosition.allCases, id: \.self) { pos in
                                Text(pos.rawValue).tag(pos)
                            }
                        }
                        .pickerStyle(.menu)
                    }
                    .padding(.leading, 12)
                }

                Divider().background(Color.white.opacity(0.06))

                Toggle("Միացնել համակարգչի մեկնարկի հետ (Launch at Login)", isOn: $config.launchAtLogin)
                    .toggleStyle(SwitchToggleStyle(tint: .cyan))
                    .font(.system(size: 12))
                    .foregroundColor(.white)
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.white.opacity(0.04))
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Color.white.opacity(0.06), lineWidth: 0.5))
            )

            // Shortcuts Card
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: "keyboard")
                        .font(.system(size: 11))
                        .foregroundColor(.cyan)
                    Text("Ստեղնաշարային շորթքաթ՝")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.white)
                    Spacer()
                    Text("⌥ + Space")
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(Color.white.opacity(0.08)))
                        .foregroundColor(.cyan)
                }

                Divider().background(Color.white.opacity(0.06))

                HStack {
                    Image(systemName: "dock.rectangle")
                        .scaleEffect(y: -1)
                        .font(.system(size: 11))
                        .foregroundColor(.cyan)
                    Text("Մենյու բառի կոճակ՝")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.white)
                    Spacer()
                    Text("Սեղմեք վերևի ստատուս բառի իկոնը")
                        .font(.system(size: 11))
                        .foregroundColor(.white.opacity(0.45))
                }
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.white.opacity(0.04))
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Color.white.opacity(0.06), lineWidth: 0.5))
            )

            Spacer()
        }
    }
}

// MARK: - 4. About View
struct AboutSettingsView: View {
    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 16) {
                // Header & Current Logo Card
                VStack(spacing: 10) {
                    if let iconUrl = Bundle.main.url(forResource: "AppIcon", withExtension: "png") ?? Bundle.main.url(forResource: "AppIcon", withExtension: "icns"),
                       let img = NSImage(contentsOf: iconUrl) {
                        Image(nsImage: img)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: 90, height: 90)
                            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                            .shadow(color: Color.black.opacity(0.4), radius: 8, y: 4)
                            .overlay(
                                RoundedRectangle(cornerRadius: 20, style: .continuous)
                                    .stroke(Color.white.opacity(0.15), lineWidth: 0.75)
                            )
                    } else {
                        Image(systemName: "dock.rectangle")
                            .scaleEffect(y: -1)
                            .font(.system(size: 54))
                            .foregroundStyle(
                                LinearGradient(colors: [Color.cyan, Color.purple], startPoint: .topLeading, endPoint: .bottomTrailing)
                            )
                    }

                    Text("TopDock")
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .foregroundColor(.white)

                    Text("Liquid Glass macOS Top Dock & App Launcher")
                        .font(.system(size: 12))
                        .foregroundColor(.white.opacity(0.6))

                    Text("Տարբերակ 1.0 (Liquid Glass Evolution)")
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundColor(.cyan.opacity(0.85))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 3)
                        .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(Color.cyan.opacity(0.12)))
                }
                .padding(.top, 10)

                // Info card
                VStack(alignment: .leading, spacing: 8) {
                    Text("🎨 Հավելվածի Լոգոյի Ընտրանքներ")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white)

                    Text("Դուք նշել էիք, որ հիմիկվա լոգոն շատ եք հավանում (այն ցուցադրված է վերևում), բայց ցանկանում եք նաև macOS ստանդարտներին համապատասխան մեծացված նոր տարբերակներ: Բոլոր նոր տարբերակները պատրաստված են Apple-ի սկվիրքլ չափանիշներով (80% լրացմամբ) և հասանելի են dock_designs_preview.html էջում:")
                        .font(.system(size: 11))
                        .foregroundColor(.white.opacity(0.65))
                        .lineSpacing(3)

                    HStack(spacing: 8) {
                        Button(action: {
                            let previewUrl = URL(fileURLWithPath: FileManager.default.currentDirectoryPath).appendingPathComponent("dock_designs_preview.html")
                            NSWorkspace.shared.open(previewUrl)
                        }) {
                            HStack(spacing: 6) {
                                Image(systemName: "safari")
                                Text("Բացել 5 Դիզայնների և Լոգոների Ինտերակտիվ Պրեվյուն...")
                            }
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(.cyan)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(RoundedRectangle(cornerRadius: 8).fill(Color.cyan.opacity(0.12)))
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.top, 4)
                }
                .padding(14)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color.white.opacity(0.04))
                        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Color.white.opacity(0.06), lineWidth: 0.5))
                )

                Spacer()
            }
            .frame(maxWidth: .infinity)
        }
    }
}
