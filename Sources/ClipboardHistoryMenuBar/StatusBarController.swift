import AppKit
import Combine
import QuartzCore
import SwiftUI

@MainActor
final class StatusBarController: NSObject {
    private struct PanelLayout {
        let frame: NSRect
        let arrowX: CGFloat
    }

    private let store: ClipboardHistoryStore
    private let shortcutStore: ShortcutSettingsStore
    private weak var settingsWindowController: SettingsWindowController?
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let hotKeyManager = GlobalHotKeyManager()
    private var cancellables = Set<AnyCancellable>()
    private let preferredPanelSize = NSSize(width: 468, height: 576)
    private let minimumPanelSize = NSSize(width: 396, height: 432)
    private let panelScreenPadding: CGFloat = 12
    private let panelAnchorSpacing: CGFloat = 8
    private let panelArrowSafeInset: CGFloat = 28
    private let panelShowAnimationDuration: CFTimeInterval = 0.18
    private let panelCloseAnimationDuration: CFTimeInterval = 0.15
    private var currentArrowX: CGFloat = 260
    private var isClosingPanel = false
    private lazy var panel: HistoryPanel = {
        let panel = HistoryPanel(
            contentRect: NSRect(origin: .zero, size: preferredPanelSize),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isFloatingPanel = true
        panel.level = .statusBar
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = true
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.moveToActiveSpace, .transient]
        panel.delegate = self
        panel.contentViewController = NSHostingController(rootView: historyView)
        panel.minSize = minimumPanelSize
        return panel
    }()

    init(
        store: ClipboardHistoryStore,
        shortcutStore: ShortcutSettingsStore,
        settingsWindowController: SettingsWindowController?
    ) {
        self.store = store
        self.shortcutStore = shortcutStore
        self.settingsWindowController = settingsWindowController
        super.init()

        configureStatusItem()
        configurePanel()
        bindShortcutUpdates()
    }

    @objc
    func togglePanel(_ sender: AnyObject?) {
        if panel.isVisible && !isClosingPanel {
            closePanel()
        } else {
            showPanel()
        }
    }

    private func configureStatusItem() {
        guard let button = statusItem.button else { return }

        let image = Self.loadMenuBarIcon()
        image?.isTemplate = true
        button.image = image
        button.action = #selector(togglePanel(_:))
        button.target = self
    }

    private static func loadMenuBarIcon() -> NSImage? {
        if let url = Bundle.main.url(forResource: "MenuBarIcon", withExtension: "png"),
           let image = NSImage(contentsOf: url) {
            image.size = NSSize(width: 22, height: 22)
            return image
        }
        return nil
    }

    private func configurePanel() {
        if let hostingView = panel.contentViewController?.view {
            hostingView.wantsLayer = true
        }

        hotKeyManager.onHotKey = { [weak self] in
            self?.togglePanel(nil)
        }
    }

    private func bindShortcutUpdates() {
        shortcutStore.$shortcut
            .sink { [weak self] shortcut in
                self?.hotKeyManager.registerShortcut(shortcut)
                self?.refreshPanelContent()
            }
            .store(in: &cancellables)
    }

    private func showPanel() {
        let layout = preferredPanelLayout()
        currentArrowX = layout.arrowX
        refreshPanelContent()

        if isClosingPanel {
            removePanelAnimations()
            panel.orderOut(nil)
            isClosingPanel = false
        }

        panel.setFrame(layout.frame, display: false)
        NSApp.activate(ignoringOtherApps: true)
        panel.orderFrontRegardless()
        panel.makeKey()
        runBounceInAnimation()
    }

    private func closePanel() {
        guard panel.isVisible, !isClosingPanel else { return }

        isClosingPanel = true
        runBounceOutAnimation { [weak self] in
            guard let self else { return }
            self.panel.orderOut(nil)
            self.isClosingPanel = false
        }
    }

    private func openSettings() {
        closePanel()
        settingsWindowController?.show()
    }

    private func refreshPanelContent() {
        if let hostingController = panel.contentViewController as? NSHostingController<MenuBarHistoryView> {
            hostingController.rootView = historyView
        }
    }

    private func preferredPanelLayout() -> PanelLayout {
        let fallbackScreen = NSScreen.screens.first(where: {
            NSMouseInRect(NSEvent.mouseLocation, $0.frame, false)
        }) ?? NSScreen.main ?? NSScreen.screens.first

        let fallbackVisibleFrame = fallbackScreen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let fallbackButtonFrame = NSRect(
            x: fallbackVisibleFrame.midX - 12,
            y: fallbackVisibleFrame.maxY,
            width: 24,
            height: 24
        )

        guard
            let button = statusItem.button,
            let buttonWindow = button.window
        else {
            return panelLayout(
                visibleFrame: fallbackVisibleFrame,
                anchorFrame: fallbackButtonFrame
            )
        }

        let buttonFrameInWindow = button.convert(button.bounds, to: nil)
        let buttonFrameOnScreen = buttonWindow.convertToScreen(buttonFrameInWindow)
        let visibleFrame = buttonWindow.screen?.visibleFrame ?? fallbackVisibleFrame

        return panelLayout(
            visibleFrame: visibleFrame,
            anchorFrame: buttonFrameOnScreen
        )
    }

    private func panelLayout(visibleFrame: NSRect, anchorFrame: NSRect) -> PanelLayout {
        let availableWidth = max(visibleFrame.width - (panelScreenPadding * 2), 320)
        let availableHeight = max(
            anchorFrame.minY - visibleFrame.minY - panelAnchorSpacing,
            visibleFrame.height - (panelScreenPadding * 2)
        )

        let width = clampedPanelDimension(
            preferred: preferredPanelSize.width,
            minimum: minimumPanelSize.width,
            maximum: availableWidth
        )
        let height = clampedPanelDimension(
            preferred: preferredPanelSize.height,
            minimum: minimumPanelSize.height,
            maximum: availableHeight
        )

        let minX = visibleFrame.minX + panelScreenPadding
        let maxX = visibleFrame.maxX - width - panelScreenPadding
        let preferredX = anchorFrame.midX - (width / 2)
        let x = min(max(preferredX, minX), maxX)

        let minY = visibleFrame.minY + panelScreenPadding
        let preferredY = anchorFrame.minY - height - panelAnchorSpacing
        let y = max(preferredY, minY)

        let arrowX = min(
            max(anchorFrame.midX - x, panelArrowSafeInset),
            width - panelArrowSafeInset
        )

        return PanelLayout(
            frame: NSRect(x: x, y: y, width: width, height: height),
            arrowX: arrowX
        )
    }

    private func clampedPanelDimension(preferred: CGFloat, minimum: CGFloat, maximum: CGFloat) -> CGFloat {
        guard maximum > 0 else { return preferred }

        if maximum < minimum {
            return maximum
        }

        return min(max(preferred, minimum), maximum)
    }

    private func runBounceInAnimation() {
        guard let layer = panelAnimationLayer() else { return }

        removePanelAnimations()
        configureAnchorPoint(for: layer)
        resetPanelAnimationState()

        let scaleAnimation = CAKeyframeAnimation(keyPath: "transform.scale")
        scaleAnimation.values = [0.94, 1.01, 1.0]
        scaleAnimation.keyTimes = [0, 0.6, 1]
        scaleAnimation.duration = panelShowAnimationDuration
        scaleAnimation.timingFunctions = [
            CAMediaTimingFunction(name: .easeOut),
            CAMediaTimingFunction(name: .easeInEaseOut)
        ]

        let opacityAnimation = CABasicAnimation(keyPath: "opacity")
        opacityAnimation.fromValue = 0
        opacityAnimation.toValue = 1
        opacityAnimation.duration = panelShowAnimationDuration
        opacityAnimation.timingFunction = CAMediaTimingFunction(name: .easeOut)

        CATransaction.begin()
        CATransaction.setCompletionBlock { [weak self] in
            Task { @MainActor [weak self] in
                self?.resetPanelAnimationState()
            }
        }
        layer.add(scaleAnimation, forKey: "panelBounceInScale")
        layer.add(opacityAnimation, forKey: "panelBounceInOpacity")
        CATransaction.commit()
    }

    private func runBounceOutAnimation(completion: @escaping @MainActor () -> Void) {
        guard let layer = panelAnimationLayer() else {
            completion()
            return
        }

        removePanelAnimations()
        configureAnchorPoint(for: layer)

        let scaleAnimation = CABasicAnimation(keyPath: "transform.scale")
        scaleAnimation.fromValue = 1.0
        scaleAnimation.toValue = 0.96
        scaleAnimation.duration = panelCloseAnimationDuration
        scaleAnimation.timingFunction = CAMediaTimingFunction(name: .easeIn)
        scaleAnimation.fillMode = .forwards
        scaleAnimation.isRemovedOnCompletion = false

        let opacityAnimation = CABasicAnimation(keyPath: "opacity")
        opacityAnimation.fromValue = 1.0
        opacityAnimation.toValue = 0.0
        opacityAnimation.duration = panelCloseAnimationDuration
        opacityAnimation.timingFunction = CAMediaTimingFunction(name: .easeIn)
        opacityAnimation.fillMode = .forwards
        opacityAnimation.isRemovedOnCompletion = false

        CATransaction.begin()
        CATransaction.setCompletionBlock {
            Task { @MainActor in
                completion()
            }
        }
        layer.add(scaleAnimation, forKey: "panelBounceOutScale")
        layer.add(opacityAnimation, forKey: "panelBounceOutOpacity")
        CATransaction.commit()
    }

    private func panelAnimationLayer() -> CALayer? {
        guard let hostingView = panel.contentViewController?.view else { return nil }
        hostingView.wantsLayer = true
        return hostingView.layer
    }

    private func removePanelAnimations() {
        panelAnimationLayer()?.removeAllAnimations()
        resetPanelAnimationState()
    }

    private func resetPanelAnimationState() {
        guard let layer = panelAnimationLayer() else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        layer.opacity = 1
        layer.transform = CATransform3DIdentity
        CATransaction.commit()
    }

    private func configureAnchorPoint(for layer: CALayer) {
        let width = max(layer.bounds.width, 1)
        let normalizedX = min(max(currentArrowX / width, 0.12), 0.88)
        setAnchorPoint(CGPoint(x: normalizedX, y: 1), for: layer)
    }

    private func setAnchorPoint(_ anchorPoint: CGPoint, for layer: CALayer) {
        let oldOrigin = CGPoint(
            x: layer.bounds.width * layer.anchorPoint.x,
            y: layer.bounds.height * layer.anchorPoint.y
        )
        let newOrigin = CGPoint(
            x: layer.bounds.width * anchorPoint.x,
            y: layer.bounds.height * anchorPoint.y
        )

        var position = layer.position
        position.x += newOrigin.x - oldOrigin.x
        position.y += newOrigin.y - oldOrigin.y

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        layer.anchorPoint = anchorPoint
        layer.position = position
        CATransaction.commit()
    }

    private var historyView: MenuBarHistoryView {
        MenuBarHistoryView(
            store: store,
            shortcutDescription: shortcutStore.shortcut?.displayString ?? "未设置",
            arrowX: currentArrowX,
            onOpenSettings: { [weak self] in
                self?.openSettings()
            }
        )
    }
}

extension StatusBarController: NSWindowDelegate {
    func windowDidResignKey(_ notification: Notification) {
        closePanel()
    }
}

private final class HistoryPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}
