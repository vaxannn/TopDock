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
            // Մուգ ապակի (նույնը, ինչ Clipboard V-ում). ուժեղ blur + մուգ շերտ, միշտ նույն տեսքով
            VisualEffectView(material: .hudWindow, blendingMode: .behindWindow, state: .active)
            Color.black.opacity(DarkGlass.dim)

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

                                Text(tab.localizedTitle(for: config.language))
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

                    // Quick EN / HY Language Switcher in Sidebar
                    HStack(spacing: 3) {
                        ForEach(AppLanguage.allCases) { lang in
                            let selected = (config.language == lang)
                            Button(action: {
                                withAnimation(.easeOut(duration: 0.15)) {
                                    config.language = lang
                                }
                            }) {
                                Text(lang.shortCode)
                                    .font(.system(size: 10, weight: selected ? .bold : .medium))
                                    .foregroundColor(selected ? .black : .white.opacity(0.65))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 4)
                                    .background(
                                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                                            .fill(selected ? Color.cyan : Color.clear)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(3)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(Color.white.opacity(0.05))
                            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(Color.white.opacity(0.07), lineWidth: 0.5))
                    )
                    .padding(.horizontal, 4)
                    .padding(.bottom, 8)

                    // Subtle Brand footer
                    HStack(spacing: 5) {
                        Image(systemName: "dock.rectangle")
                            .scaleEffect(y: -1)
                            .font(.system(size: 9))
                            .foregroundColor(.cyan.opacity(0.7))
                        Text("TopDock v\(L10n.appVersion())")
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
                            AboutSettingsView(config: config)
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
                Text(L10n.text("Manage Dock Apps", hy: "Դոկի հավելվածների կառավարում", lang: config.language))
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                Text(L10n.text(
                    "Pin or remove shortcuts anytime. Removing an app only unpins it from TopDock — it is never deleted from macOS.",
                    hy: "Կարող եք ավելացնել կամ հեռացնել շորթքաթները (սրանով macOS-ից հավելվածը չի ջնջվում, այլ միայն հանվում է TopDock-ից):",
                    lang: config.language
                ))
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

                    TextField(
                        L10n.text(
                            "Search and pin an app (e.g. Safari, Terminal, Telegram)...",
                            hy: "Փնտրել և ավելացնել հավելված (օրինակ՝ Telegram, Safari, Chrome)...",
                            lang: config.language
                        ),
                        text: $uiState.newAppSearchText
                    )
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
                        Text(L10n.text("Choose App...", hy: "Ընտրել ֆայլ...", lang: config.language))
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
                .help(L10n.text("Add any application from Finder", hy: "Ավելացնել ցանկացած ֆայլ Finder-ից", lang: config.language))
            }

            // Search Results Dropdown in Settings
            if !uiState.newAppSearchText.isEmpty {
                let filtered = searchManager.searchApps(matching: uiState.newAppSearchText)

                if !filtered.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(L10n.text("Search results (click + to pin):", hy: "Որոնման արդյունքներ (սեղմեք + ավելացնելու համար)՝", lang: config.language))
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
                Text(
                    L10n.text(
                        "Pinned Applications (\(config.items.count))",
                        hy: "Ընթացիկ կցված հավելվածներ (\(config.items.count))",
                        lang: config.language
                    )
                )
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundColor(.white.opacity(0.9))

                Spacer()

                Button(L10n.text("Restore Defaults", hy: "Վերականգնել ստանդարտները", lang: config.language)) {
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
                    Text(L10n.text("No applications pinned.", hy: "Ոչ մի հավելված կցված չէ:", lang: config.language))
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
                                .help(L10n.text("Move up", hy: "Տեղափոխել առաջ", lang: config.language))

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
                                .help(L10n.text("Move down", hy: "Տեղափոխել հետ", lang: config.language))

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
                                .help(L10n.text("Remove shortcut from TopDock", hy: "Հեռացնել շորթքաթը TopDock-ից", lang: config.language))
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
        panel.prompt = L10n.text("Pin to Dock", hy: "Կցել Դոկին", lang: config.language)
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
                    Text(L10n.text("Appearance & Layout", hy: "Արտաքին տեսք և չափսեր", lang: config.language))
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    Text(L10n.text(
                        "Customize dock width, icon sizing, glass style, and row wrapping.",
                        hy: "Կարգավորեք դոկի լայնությունը, իկոնների մեծությունը և տողերի բաշխումը:",
                        lang: config.language
                    ))
                        .font(.system(size: 11))
                        .foregroundColor(.white.opacity(0.55))
                }

                // Max Apps Per Row Card
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: "rectangle.split.3x1")
                            .font(.system(size: 11))
                            .foregroundColor(.cyan)
                        Text(L10n.text("Max apps per row:", hy: "Մաքսիմում հավելվածներ մեկ շարքում՝", lang: config.language))
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.white)
                        Spacer()
                        Text(L10n.text("\(config.maxAppsPerRow) apps", hy: "\(config.maxAppsPerRow) հատ", lang: config.language))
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

                    Text(L10n.text(
                        "When pinned apps exceed this count, TopDock automatically wraps into additional rows.",
                        hy: "Երբ հավելվածների քանակը գերազանցի այս թիվը, դոկը ավտոմատ կավելացնի հաջորդ տողը:",
                        lang: config.language
                    ))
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
                        Text(L10n.text("Dock width preset:", hy: "Դոկի լայնության ռեժիմ՝", lang: config.language))
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.white)
                    }

                    Picker("", selection: $config.widthMode) {
                        ForEach(DockWidthMode.allCases, id: \.self) { mode in
                            Text(mode.localizedTitle(for: config.language)).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)

                    HStack {
                        Text(L10n.text("Custom width:", hy: "Պատվիրված լայնություն՝", lang: config.language))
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
                        Text(L10n.text("Icon size:", hy: "Իկոնի չափս՝", lang: config.language))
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
                        Text(L10n.text("Small (36px)", hy: "Փոքր (36px)", lang: config.language)).font(.system(size: 9.5)).foregroundColor(.white.opacity(0.35))
                        Spacer()
                        Text(L10n.text("Standard (54px)", hy: "Ստանդարտ (54px)", lang: config.language)).font(.system(size: 9.5)).foregroundColor(.white.opacity(0.35))
                        Spacer()
                        Text(L10n.text("Large (84px)", hy: "Մեծ (84px)", lang: config.language)).font(.system(size: 9.5)).foregroundColor(.white.opacity(0.35))
                    }
                }
                .padding(14)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color.white.opacity(0.04))
                        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Color.white.opacity(0.06), lineWidth: 0.5))
                )

                // Glass Blur Material Card
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: "sparkles")
                            .font(.system(size: 11))
                            .foregroundColor(.cyan)
                        Text(L10n.text("Glass Style (Liquid Glass):", hy: "Դիզայնի Ոճ (Liquid Glass Էֆեկտ)՝", lang: config.language))
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.white)
                        Spacer()
                        Picker("", selection: $config.glassStyle) {
                            ForEach(GlassMaterialStyle.allCases, id: \.self) { style in
                                Text(style.localizedTitle(for: config.language)).tag(style)
                            }
                        }
                        .pickerStyle(.menu)
                    }

                    Text(L10n.text(
                        "Choose from 6 native macOS frosted glass materials.",
                        hy: "Ընտրեք 6 գերժամանակակից, ուժեղ blur եղած և կոմպակտ դիզայններից մեկը:",
                        lang: config.language
                    ))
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
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                // Header
                VStack(alignment: .leading, spacing: 3) {
                    Text(L10n.text("Behavior & Language", hy: "Վարքագիծ և լեզու", lang: config.language))
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    Text(L10n.text(
                        "Configure interactivity, startup behavior, shortcuts, and interface language.",
                        hy: "Կառավարեք ինտերակտիվությունը, լեզուն և ֆունկցիաները:",
                        lang: config.language
                    ))
                        .font(.system(size: 11))
                        .foregroundColor(.white.opacity(0.55))
                }

                // Language Selection Card
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: "globe")
                            .font(.system(size: 11))
                            .foregroundColor(.cyan)
                        Text(L10n.text("Interface Language:", hy: "Ինտերֆեյսի լեզու՝", lang: config.language))
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.white)
                        Spacer()
                        Picker("", selection: $config.language) {
                            ForEach(AppLanguage.allCases) { lang in
                                Text(lang.displayName).tag(lang)
                            }
                        }
                        .pickerStyle(.segmented)
                        .frame(width: 220)
                    }
                }
                .padding(14)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color.white.opacity(0.04))
                        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Color.white.opacity(0.06), lineWidth: 0.5))
                )

                // Automation Card
                VStack(alignment: .leading, spacing: 12) {
                    Toggle(
                        L10n.text(
                            "Auto-hide dock after launching an app",
                            hy: "Ավտոմատ փակել դոկը հավելվածը բացելուց հետո",
                            lang: config.language
                        ),
                        isOn: $config.autoHideOnLaunch
                    )
                        .toggleStyle(SwitchToggleStyle(tint: .cyan))
                        .font(.system(size: 12))
                        .foregroundColor(.white)

                    Divider().background(Color.white.opacity(0.06))

                    Toggle(
                        L10n.text(
                            "Show active indicators for running apps",
                            hy: "Ցույց տալ ակտիվ/աշխատող հավելվածների լուսավոր կետիկները",
                            lang: config.language
                        ),
                        isOn: $config.showRunningDots
                    )
                        .toggleStyle(SwitchToggleStyle(tint: .cyan))
                        .font(.system(size: 12))
                        .foregroundColor(.white)

                    if config.showRunningDots {
                        HStack {
                            Text(L10n.text("Indicator style:", hy: "Կետիկի դիրքը՝", lang: config.language))
                                .font(.system(size: 11.5))
                                .foregroundColor(.white.opacity(0.7))
                            Spacer()
                            Picker("", selection: $config.runningDotPosition) {
                                ForEach(RunningDotPosition.allCases, id: \.self) { pos in
                                    Text(pos.localizedTitle(for: config.language)).tag(pos)
                                }
                            }
                            .pickerStyle(.menu)
                        }
                        .padding(.leading, 12)
                    }

                    Divider().background(Color.white.opacity(0.06))

                    Toggle(
                        L10n.text(
                            "Launch at Login",
                            hy: "Միացնել համակարգչի մեկնարկի հետ (Launch at Login)",
                            lang: config.language
                        ),
                        isOn: $config.launchAtLogin
                    )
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
                        Text(L10n.text("Keyboard shortcut:", hy: "Ստեղնաշարային շորթքաթ՝", lang: config.language))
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
                        Text(L10n.text("Menu bar button:", hy: "Մենյու բարի կոճակ՝", lang: config.language))
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.white)
                        Spacer()
                        Text(L10n.text("Click the top menu bar icon", hy: "Սեղմեք վերևի ստատուս բարի իկոնը", lang: config.language))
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
}

// MARK: - 4. About View
struct AboutSettingsView: View {
    @ObservedObject var config: DockConfig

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

                    Text(
                        L10n.text(
                            "Version \(L10n.appVersion()) (Liquid Glass)",
                            hy: "Տարբերակ \(L10n.appVersion()) (Liquid Glass)",
                            lang: config.language
                        )
                    )
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundColor(.cyan.opacity(0.85))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 3)
                        .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(Color.cyan.opacity(0.12)))
                }
                .padding(.top, 10)

                // Info card
                VStack(alignment: .leading, spacing: 8) {
                    Text(L10n.text("About TopDock", hy: "TopDock-ի մասին", lang: config.language))
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white)

                    Text(L10n.text(
                        "A lightweight, native Liquid Glass dropdown dock right beneath the macOS Menu Bar. Built with Swift & AppKit for instant app search, drag-and-drop pinning, and 0.0% idle CPU.",
                        hy: "Թեթև և արագ Liquid Glass դոկ՝ անմիջապես macOS մենյու բարի տակ։ Ստեղծված է Swift և AppKit-ով՝ հավելվածների ակնթարթային որոնման, drag-and-drop կցման և 0.0% idle CPU աշխատանքի համար։",
                        lang: config.language
                    ))
                        .font(.system(size: 11))
                        .foregroundColor(.white.opacity(0.65))
                        .lineSpacing(3)

                    HStack(spacing: 8) {
                        Button(action: {
                            if let url = URL(string: "https://github.com/vaxannn/TopDock") {
                                NSWorkspace.shared.open(url)
                            }
                        }) {
                            HStack(spacing: 6) {
                                Image(systemName: "link")
                                Text(L10n.text("GitHub Releases", hy: "GitHub թողարկումներ", lang: config.language))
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
