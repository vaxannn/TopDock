import Cocoa
import SwiftUI
import Combine

final class DockKeyPanel: NSPanel {
    override var canBecomeKey: Bool {
        return true
    }

    override var canBecomeMain: Bool {
        return true
    }
}

@MainActor
public final class DockPanelController: NSObject, NSWindowDelegate {
    public static let shared = DockPanelController()

    private var panel: NSPanel?
    private var globalClickMonitor: Any?
    private let config = DockConfig.shared
    private var cancellables = Set<AnyCancellable>()

    public var isVisible: Bool {
        panel?.isVisible ?? false
    }

    private override init() {
        super.init()
        setupObservers()
    }

    private func setupObservers() {
        Publishers.Merge4(
            config.$items.map { _ in () },
            config.$maxAppsPerRow.map { _ in () },
            config.$widthMode.map { _ in () },
            config.$iconSize.map { _ in () }
        )
        .debounce(for: .milliseconds(50), scheduler: RunLoop.main)
        .sink { [weak self] in
            guard let self = self, let p = self.panel, p.isVisible else { return }
            self.updatePanelGeometry(panel: p, statusButton: nil)
        }
        .store(in: &cancellables)
    }

    public func togglePanel(relativeTo statusButton: NSStatusBarButton? = nil) {
        if isVisible {
            hidePanel()
        } else {
            showPanel(relativeTo: statusButton)
        }
    }

    public func showPanel(relativeTo statusButton: NSStatusBarButton? = nil) {
        let p = getOrCreatePanel()

        updatePanelGeometry(panel: p, statusButton: statusButton)

        p.alphaValue = 0.0
        p.orderFrontRegardless()
        p.makeKey()
        NSApp.activate(ignoringOtherApps: true)

        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.2
            context.timingFunction = CAMediaTimingFunction(name: .easeOut)
            p.animator().alphaValue = 1.0
        }

        // Setup global click outside monitor
        if globalClickMonitor == nil {
            globalClickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] event in
                guard let self = self, let panel = self.panel, panel.isVisible else { return }
                let mouseLoc = NSEvent.mouseLocation
                if !panel.frame.contains(mouseLoc) {
                    // Check if clicked the status bar button itself
                    if let btn = statusButton, let btnWin = btn.window {
                        let btnFrame = btnWin.convertToScreen(btn.bounds)
                        if btnFrame.contains(mouseLoc) {
                            return
                        }
                    }
                    self.hidePanel()
                }
            }
        }
    }

    public func hidePanel() {
        guard let p = panel, p.isVisible else { return }

        DockUIState.shared.itemMarkedForDeletion = nil
        AppSearchManager.shared.searchQuery = ""

        NSAnimationContext.runAnimationGroup({ context in
            context.duration = 0.15
            context.timingFunction = CAMediaTimingFunction(name: .easeIn)
            p.animator().alphaValue = 0.0
        }, completionHandler: {
            DispatchQueue.main.async {
                p.orderOut(nil)
            }
        })

        if let monitor = globalClickMonitor {
            NSEvent.removeMonitor(monitor)
            globalClickMonitor = nil
        }
    }

    private func getOrCreatePanel() -> NSPanel {
        if let existing = panel {
            return existing
        }

        let p = DockKeyPanel(
            contentRect: NSRect(x: 0, y: 0, width: config.customWidth, height: 260),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = true
        p.level = .statusBar
        p.isMovableByWindowBackground = false
        p.delegate = self

        let overlayView = DockOverlayView(
            config: config,
            searchManager: .shared,
            onLaunchApp: { [weak self] in
                if self?.config.autoHideOnLaunch == true {
                    self?.hidePanel()
                }
            },
            onOpenSettings: { [weak self] in
                self?.hidePanel()
                SettingsWindowController.shared.showSettings()
            }
        )

        let hostingView = NSHostingView(rootView: overlayView)
        p.contentView = hostingView

        self.panel = p
        return p
    }

    private func updatePanelGeometry(panel: NSPanel, statusButton: NSStatusBarButton?) {
        guard let screen = NSScreen.main else { return }

        let screenFrame = screen.visibleFrame

        let desiredWidth: CGFloat
        switch config.widthMode {
        case .compact: desiredWidth = min(DockWidthMode.compact.baseWidth, screenFrame.width - 40)
        case .medium: desiredWidth = min(DockWidthMode.medium.baseWidth, screenFrame.width - 40)
        case .wide: desiredWidth = min(DockWidthMode.wide.baseWidth, screenFrame.width - 40)
        case .screenWidth: desiredWidth = screenFrame.width - 32
        }

        let actualWidth = max(desiredWidth, min(config.customWidth, screenFrame.width - 32))

        // Calculate height based on rows of apps
        let itemsCount = max(1, config.items.count)
        let rows = Int(ceil(Double(itemsCount) / Double(max(1, config.maxAppsPerRow))))
        let rowHeight = config.iconSize + 28
        let minHeight: CGFloat = 210
        let estimatedHeight = min(560, max(minHeight, CGFloat(92 + (rows * Int(rowHeight)))))

        // Anchor below menu bar
        let topY = screenFrame.maxY - 6 // Right beneath menu bar
        let originX: CGFloat

        if let button = statusButton, let btnWin = button.window {
            let btnScreenRect = btnWin.convertToScreen(button.bounds)
            let idealX = btnScreenRect.midX - (actualWidth / 2)
            originX = min(max(screenFrame.minX + 16, idealX), screenFrame.maxX - actualWidth - 16)
        } else {
            originX = screenFrame.midX - (actualWidth / 2)
        }

        let originY = topY - estimatedHeight

        panel.setFrame(NSRect(x: originX, y: originY, width: actualWidth, height: estimatedHeight), display: true)
    }

    public func windowDidResignKey(_ notification: Notification) {
        DockUIState.shared.itemMarkedForDeletion = nil
    }
}
