import SwiftUI
import Cocoa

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
        NavigationSplitView {
            List(SettingsTab.allCases, selection: $uiState.selectedTab) { tab in
                Label(tab.rawValue, systemImage: tab.systemIcon)
                    .tag(tab)
            }
            .listStyle(.sidebar)
            .navigationSplitViewColumnWidth(min: 170, ideal: 190, max: 230)
        } detail: {
            ZStack {
                VisualEffectView(material: .windowBackground, blendingMode: .behindWindow)
                    .ignoresSafeArea()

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
                .padding(22)
            }
        }
        .frame(minWidth: 700, idealWidth: 760, minHeight: 500, idealHeight: 540)
    }
}

// MARK: - 1. Pinned Apps Management View
struct PinnedAppsSettingsView: View {
    @ObservedObject var config: DockConfig
    @ObservedObject var searchManager: AppSearchManager
    @ObservedObject var uiState: SettingsUIState

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Header
            VStack(alignment: .leading, spacing: 4) {
                Text("Դոկի հավելվածների կառավարում")
                    .font(.title2.bold())
                Text("Կարող եք ավելացնել կամ հեռացնել շորթքաթները (սրանով macOS-ից հավելվածը չի ջնջվում, այլ միայն հանվում է TopDock-ից):")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }

            // Quick Search Add Box
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)
                TextField("Փնտրել և ավելացնել հավելված (օրինակ՝ Telegram, Safari, Xcode)...", text: $uiState.newAppSearchText)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit {
                        let matches = searchManager.searchApps(matching: uiState.newAppSearchText)
                        if let first = matches.first {
                            config.addItem(DockItem(name: first.name, bundleIdentifier: first.bundleIdentifier, path: first.path))
                            uiState.newAppSearchText = ""
                        }
                    }

                if !uiState.newAppSearchText.isEmpty {
                    Button("Մաքրել") {
                        uiState.newAppSearchText = ""
                    }
                }

                Button(action: selectCustomAppFromFinder) {
                    Label("Ընտրել ֆայլ...", systemImage: "folder.badge.plus")
                }
            }

            // Search Results in Settings
            if !uiState.newAppSearchText.isEmpty {
                let filtered = searchManager.searchApps(matching: uiState.newAppSearchText)

                if !filtered.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Որոնման արդյունքներ (սեղմեք + կոճակը ավելացնելու համար)՝")
                            .font(.caption.bold())
                            .foregroundColor(.accentColor)

                        ScrollView {
                            LazyVStack(spacing: 4) {
                                ForEach(filtered.prefix(8)) { app in
                                    HStack(spacing: 10) {
                                        Image(nsImage: app.icon)
                                            .resizable()
                                            .aspectRatio(contentMode: .fit)
                                            .frame(width: 24, height: 24)
                                        VStack(alignment: .leading, spacing: 1) {
                                            Text(app.name)
                                                .font(.body)
                                            Text(app.path)
                                                .font(.caption2)
                                                .foregroundColor(.secondary)
                                                .lineLimit(1)
                                        }
                                        Spacer()
                                        Button(action: {
                                            config.addItem(DockItem(name: app.name, bundleIdentifier: app.bundleIdentifier, path: app.path))
                                            uiState.newAppSearchText = ""
                                        }) {
                                            Label("Ավելացնել", systemImage: "plus")
                                        }
                                        .buttonStyle(.borderedProminent)
                                        .controlSize(.small)
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 4)
                                    .background(Color.primary.opacity(0.04))
                                    .cornerRadius(6)
                                }
                            }
                        }
                        .frame(maxHeight: 140)
                    }
                    .padding(8)
                    .background(Color.primary.opacity(0.03))
                    .cornerRadius(8)
                } else {
                    HStack {
                        Text("«\(uiState.newAppSearchText)» հարցմամբ հավելված չի գտնվել:")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Spacer()
                    }
                    .padding(8)
                }
            }

            Divider()

            // List of Current Pinned Items
            HStack {
                Text("Ընթացիկ կցված հավելվածներ (\(config.items.count))")
                    .font(.headline)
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
                .buttonStyle(.link)
            }

            if config.items.isEmpty {
                VStack(spacing: 8) {
                    Spacer()
                    Image(systemName: "square.dashed")
                        .font(.system(size: 36))
                        .foregroundColor(.secondary)
                    Text("Ոչ մի հավելված կցված չէ:")
                        .foregroundColor(.secondary)
                    Spacer()
                }
            } else {
                List {
                    ForEach(Array(config.items.enumerated()), id: \.element.id) { index, item in
                        HStack(spacing: 12) {
                            Image(nsImage: item.icon)
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .frame(width: 32, height: 32)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.name)
                                    .font(.system(size: 13, weight: .semibold))
                                Text(item.path)
                                    .font(.system(size: 10))
                                    .foregroundColor(.secondary)
                                    .lineLimit(1)
                            }

                            Spacer()

                            // Move Up
                            Button(action: {
                                if index > 0 {
                                    config.items.swapAt(index, index - 1)
                                }
                            }) {
                                Image(systemName: "arrow.up")
                                    .font(.system(size: 11))
                            }
                            .buttonStyle(.plain)
                            .disabled(index == 0)
                            .help("Տեղափոխել առաջ")

                            // Move Down
                            Button(action: {
                                if index < config.items.count - 1 {
                                    config.items.swapAt(index, index + 1)
                                }
                            }) {
                                Image(systemName: "arrow.down")
                                    .font(.system(size: 11))
                            }
                            .buttonStyle(.plain)
                            .disabled(index == config.items.count - 1)
                            .help("Տեղափոխել հետ")

                            // Remove Shortcut Button
                            Button(action: {
                                withAnimation {
                                    config.removeItem(id: item.id)
                                }
                            }) {
                                Image(systemName: "trash")
                                    .font(.system(size: 12))
                                    .foregroundColor(.red.opacity(0.85))
                            }
                            .buttonStyle(.plain)
                            .help("Հեռացնել շորթքաթը TopDock-ից")
                        }
                        .padding(.vertical, 4)
                    }
                }
                .listStyle(.inset)
                .cornerRadius(10)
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

// MARK: - 2. Appearance & Dimensions View
struct AppearanceSettingsView: View {
    @ObservedObject var config: DockConfig

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Արտաքին տեսք և չափսեր")
                        .font(.title2.bold())
                    Text("Կարգավորեք դոկի լայնությունը, իկոնների մեծությունը և տողերի բաշխումը:")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }

                // Max Apps Per Row
                GroupBox(label: Label("Հավելվածների քանակ մեկ տողում", systemImage: "rectangle.split.3x1")) {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Մաքսիմում հավելվածներ մեկ շարքում՝")
                            Spacer()
                            Text("\(config.maxAppsPerRow) հատ")
                                .bold()
                        }

                        Slider(
                            value: Binding(
                                get: { Double(config.maxAppsPerRow) },
                                set: { config.maxAppsPerRow = Int($0) }
                            ),
                            in: 3...16,
                            step: 1
                        )

                        Text("Երբ հավելվածների քանակը գերազանցի այս թիվը, դոկը ավտոմատ կավելացնի հաջորդ տողը:")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(8)
                }

                // Dock Width & Scaling
                GroupBox(label: Label("Դոկի լայնություն և մասշտաբ", systemImage: "arrow.left.and.right.square")) {
                    VStack(alignment: .leading, spacing: 12) {
                        Picker("Լայնության ռեժիմ՝", selection: $config.widthMode) {
                            ForEach(DockWidthMode.allCases, id: \.self) { mode in
                                Text(mode.rawValue).tag(mode)
                            }
                        }
                        .pickerStyle(.segmented)

                        HStack {
                            Text("Լայնության չափս (Pixels)՝")
                            Spacer()
                            Text("\(Int(config.customWidth)) px")
                                .bold()
                        }

                        Slider(value: $config.customWidth, in: 420...1400, step: 20)

                        Text("Կարող եք դոկը լայնացնել կամ նեղացնել՝ համապատասխանեցնելով ձեր էկրանին:")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(8)
                }

                // Icon Size
                GroupBox(label: Label("Իկոնների չափս", systemImage: "square.resize")) {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Իկոնի չափս՝")
                            Spacer()
                            Text("\(Int(config.iconSize)) x \(Int(config.iconSize)) px")
                                .bold()
                        }

                        Slider(value: $config.iconSize, in: 36...84, step: 2)

                        HStack(spacing: 16) {
                            Text("Փոքր (36px)").font(.caption).foregroundColor(.secondary)
                            Spacer()
                            Text("Ստանդարտ (54px)").font(.caption).foregroundColor(.secondary)
                            Spacer()
                            Text("Մեծ (84px)").font(.caption).foregroundColor(.secondary)
                        }
                    }
                    .padding(8)
                }

                // Glass Blur Material
                GroupBox(label: Label("Liquid Glass Էֆեկտ", systemImage: "sparkles")) {
                    VStack(alignment: .leading, spacing: 8) {
                        Picker("Ապակու ոճ՝", selection: $config.glassStyle) {
                            ForEach(GlassMaterialStyle.allCases, id: \.self) { style in
                                Text(style.rawValue).tag(style)
                            }
                        }
                        .pickerStyle(.menu)

                        Text("macOS Vibrant Liquid Glass շերտ, որը մեղմացնում և լղոզում է հետևի ֆոնը:")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(8)
                }
            }
        }
    }
}

// MARK: - 3. Behavior View
struct BehaviorSettingsView: View {
    @ObservedObject var config: DockConfig

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Ծրագրի վարքագիծ")
                    .font(.title2.bold())
                Text("Կառավարեք ինտերակտիվությունը և ֆունկցիաները:")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }

            GroupBox(label: Label("Ավտոմատացում", systemImage: "bolt.fill")) {
                VStack(alignment: .leading, spacing: 14) {
                    Toggle("Ավտոմատ փակել դոկը հավելվածը բացելուց հետո", isOn: $config.autoHideOnLaunch)
                    Toggle("Ցույց տալ ակտիվ/աշխատող հավելվածների լուսավոր կետիկները", isOn: $config.showRunningDots)
                    Toggle("Միացնել համակարգչի մեկնարկի հետ (Launch at Login)", isOn: $config.launchAtLogin)
                }
                .padding(8)
            }

            GroupBox(label: Label("Արագ կանչման եղանակներ", systemImage: "keyboard")) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Մենյու բառի կոճակ՝")
                            .font(.subheadline)
                        Spacer()
                        Text("Սեղմեք վերևի ստատուս բառի իկոնը")
                            .foregroundColor(.secondary)
                    }
                    Divider()
                    HStack {
                        Text("Ստեղնաշարային շորթքաթ՝")
                            .font(.subheadline)
                        Spacer()
                        Text("⌥ + Space (կամ Menu Bar քլիք)")
                            .foregroundColor(.secondary)
                    }
                }
                .padding(8)
            }

            Spacer()
        }
    }
}

// MARK: - 4. About View
struct AboutSettingsView: View {
    var body: some View {
        VStack(spacing: 16) {
            Spacer()

            if let img = NSImage(named: "AppIcon") ?? NSImage(contentsOfFile: "/Users/vaxan/.gemini/antigravity-ide/scratch/TopDock/Resources/AppIcon.png") {
                Image(nsImage: img)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 96, height: 96)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .shadow(radius: 8)
            }

            Text("TopDock")
                .font(.system(size: 24, weight: .bold, design: .rounded))

            Text("Liquid Glass macOS Top Dock & App Launcher")
                .font(.subheadline)
                .foregroundColor(.secondary)

            Text("Տարբերակ 1.0 (Build 1)")
                .font(.caption)
                .foregroundColor(.secondary)

            Divider()
                .frame(maxWidth: 400)

            VStack(alignment: .leading, spacing: 8) {
                Text("Առաջարկվող այլընտրանքային անվանումներ՝")
                    .font(.caption.bold())
                    .foregroundColor(.secondary)

                Text("1. TopDock • 2. GlassDock • 3. AeroDock • 4. DropDock • 5. SkyDock\n6. NovaDock • 7. FloatBar • 8. MenuBarDock • 9. ApexDock • 10. ZenDock")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }

            Spacer()
        }
        .frame(maxWidth: .infinity)
    }
}
