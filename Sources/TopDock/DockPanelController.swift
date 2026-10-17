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
    private weak var currentStatusButton: NSStatusBarButton?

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
            guard let self = self, let p = self.panel, p.isVisible, p.windowNumber > 0 else { return }
            self.updatePanelGeometry(panel: p, statusButton: self.currentStatusButton)
        }
        .store(in: &cancellables)
    }

    public func togglePanel(relativeTo statusButton: NSStatusBarButton? = nil) {
        if let button = statusButton {
            self.currentStatusButton = button
        }
        if isVisible {
            hidePanel()
        } else {
            showPanel(relativeTo: statusButton)
        }
    }

    public func showPanel(relativeTo statusButton: NSStatusBarButton? = nil) {
        if let button = statusButton {
            self.currentStatusButton = button
        }
        AppSearchManager.shared.refreshApplications()
        let p = getOrCreatePanel()

        updatePanelGeometry(panel: p, statusButton: self.currentStatusButton)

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
                    if let btn = self.currentStatusButton, let btnWin = btn.window {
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
            contentRect: NSRect(x: 0, y: 0, width: 480, height: 220),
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
        hostingView.autoresizingMask = [.width, .height]
        hostingView.frame = p.contentView?.bounds ?? NSRect(x: 0, y: 0, width: 480, height: 220)
        p.contentView = hostingView

        self.panel = p
        return p
    }

    private func updatePanelGeometry(panel: NSPanel, statusButton: NSStatusBarButton?) {
        guard let screen = NSScreen.main, panel.windowNumber > 0 else { return }

        let screenFrame = screen.visibleFrame

        // Calculate dynamic width based on number of items and icon size
        let itemWidth: CGFloat = config.iconSize + 22
        let appsInRow = min(config.maxAppsPerRow, max(1, config.items.count))
        let gridContentWidth = CGFloat(appsInRow) * itemWidth + CGFloat(max(0, appsInRow - 1)) * 12 + 64
        let minDockWidth: CGFloat = 460
        let actualWidth = max(minDockWidth, min(gridContentWidth, screenFrame.width - 40))

        // Calculate height based on rows of apps so 2nd and subsequent rows NEVER clip app titles or dots
        let itemsCount = max(1, config.items.count)
        let rows = max(1, Int(ceil(Double(itemsCount) / Double(max(1, config.maxAppsPerRow)))))

        // Top bar (search + actions + padding + divider): 54px
        // Footer (app count + row adjuster + padding): 38px
        // Grid padding (top 8 + bottom 8): 16px
        // Each row: config.iconSize + 28px (icon + label + badge)
        // Spacing between rows: 14px
        let rowHeight = config.iconSize + 28
        let totalGridHeight = (CGFloat(rows) * rowHeight) + (CGFloat(max(0, rows - 1)) * 14) + 16
        let calculatedHeight = 54 + totalGridHeight + 38
        let estimatedHeight = min(screenFrame.height - 40, max(195, calculatedHeight))

        // Anchor below menu bar
        let topY = screenFrame.maxY - 6
        let originX: CGFloat

        let buttonToUse = statusButton ?? currentStatusButton
        if let button = buttonToUse, let btnWin = button.window {
            let btnScreenRect = btnWin.convertToScreen(button.bounds)
            let idealX = btnScreenRect.midX - (actualWidth / 2)
            originX = min(max(screenFrame.minX + 16, idealX), screenFrame.maxX - actualWidth - 16)
        } else if panel.isVisible && panel.frame.origin.x > screenFrame.minX {
            let currentMidX = panel.frame.midX
            let idealX = currentMidX - (actualWidth / 2)
            originX = min(max(screenFrame.minX + 16, idealX), screenFrame.maxX - actualWidth - 16)
        } else {
            originX = screenFrame.midX - (actualWidth / 2)
        }

        let originY = topY - estimatedHeight

        let targetRect = NSRect(x: originX, y: originY, width: actualWidth, height: estimatedHeight)
        if panel.frame != targetRect {
            panel.setFrame(targetRect, display: true, animate: false)
        }
    }

    public func windowDidResignKey(_ notification: Notification) {
        DockUIState.shared.itemMarkedForDeletion = nil
    }
}
