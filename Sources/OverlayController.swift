import AppKit

final class OverlayWindow: NSWindow {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

final class OverlayController {
    private var window: OverlayWindow?
    private var view: SnowView?
    private var screenFrame: CGRect = .zero
    private var windowHeight: CGFloat = 0

    func apply(_ snapshot: DockSnapshot) {
        guard let layout = snapshot.layout else {
            hide()
            return
        }
        let cfg = AppSettings.shared.config
        guard cfg.visible else {
            hide()
            return
        }
        let screen = layout.screenFrame
        let windowFrame = CGRect(
            x: screen.minX,
            y: screen.minY,
            width: screen.width,
            height: layout.dockRect.height + 150
        )
        let wasVisible = window?.isVisible ?? false
        ensureWindow(windowFrame: windowFrame)
        view?.compact = (snapshot.mode == .occluded)
        view?.layout = layout
        view?.config = cfg
        window?.orderFrontRegardless()
        view?.setPaused(false)
        if !wasVisible {
            view?.restartSnowfall()
        }
    }

    func hide() {
        view?.setPaused(true)
        window?.orderOut(nil)
    }

    func redraw() {
        view?.needsDisplay = true
    }

    private func ensureWindow(windowFrame: CGRect) {
        if self.window != nil, screenFrame == windowFrame, abs(windowHeight - windowFrame.height) < 0.5 {
            return
        }
        window?.orderOut(nil)

        let frame = windowFrame
        let w = OverlayWindow(contentRect: frame, styleMask: .borderless,
                              backing: .buffered, defer: false)
        w.isOpaque = false
        w.backgroundColor = .clear
        w.hasShadow = false
        // Dock 的窗口层级是 20；21 刚好在其上、菜单栏（24）之下
        w.level = NSWindow.Level(rawValue: 21)
        w.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        w.ignoresMouseEvents = true
        w.isMovable = false
        w.isReleasedWhenClosed = false
        w.animationBehavior = .none
        w.appearance = NSAppearance(named: .darkAqua)

        let v = SnowView(frame: CGRect(origin: .zero, size: CGSize(width: frame.width, height: frame.height)))
        v.autoresizingMask = [.width, .height]
        w.contentView = v

        self.window = w
        self.view = v
        self.screenFrame = frame
        self.windowHeight = frame.height
        w.orderFrontRegardless()
    }
}
