import AppKit
import ApplicationServices

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let settings = AppSettings.shared
    private let monitor = DockMonitor()
    private let overlay = OverlayController()
    private var statusItem: NSStatusItem?
    private var settingsWC: SettingsWindowController?
    private var showItem: NSMenuItem?
    private var fitItem: NSMenuItem?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        setupStatusItem()

        monitor.onChange = { [weak self] snapshot in
            guard let self else { return }
            self.overlay.apply(snapshot)
            self.settingsWC?.updateStatus(snapshot)
            self.fitItem?.title = Self.fitTitle(snapshot)
        }

        settings.onChange = { [weak self] in
            guard let self else { return }
            self.overlay.apply(self.monitor.snapshot)
            self.overlay.redraw()
            self.showItem?.state = self.settings.config.visible ? .on : .off
        }

        monitor.start()
        overlay.apply(monitor.snapshot)

        settingsWC = SettingsWindowController()
        settingsWC?.onRescan = { [weak self] in self?.monitor.refresh() }
        settingsWC?.onPermission = { [weak self] in self?.openAccessibility() }
        settingsWC?.updateStatus(monitor.snapshot)

        if !settings.hasLaunched {
            settings.hasLaunched = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { [weak self] in
                self?.showSettings()
            }
        }

        if !AXIsProcessTrusted(), !UserDefaults.standard.bool(forKey: "didPromptAX") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { [weak self] in
                self?.monitor.requestAccessibilityPromptIfNeeded()
            }
        }

        NSWorkspace.shared.notificationCenter.addObserver(
            self,
            selector: #selector(screenParametersChanged),
            name: NSApplication.didChangeScreenParametersNotification,
            object: nil
        )
    }

    func applicationWillTerminate(_ notification: Notification) {
        monitor.stop()
    }

    private func setupStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = item.button {
            if let image = NSImage(systemSymbolName: "snowflake", accessibilityDescription: "SnowDock") {
                image.isTemplate = true
                button.image = image
                button.imagePosition = .imageOnly
            } else {
                button.title = "❄︎"
            }
            button.toolTip = "SnowDock β"
        }

        let menu = NSMenu()
        let header = NSMenuItem(title: "SnowDock β 0.2.1", action: nil, keyEquivalent: "")
        header.isEnabled = false
        menu.addItem(header)

        let fit = NSMenuItem(title: "正在检测 Dock…", action: nil, keyEquivalent: "")
        fit.isEnabled = false
        menu.addItem(fit)
        fitItem = fit

        menu.addItem(.separator())

        let show = NSMenuItem(title: "显示积雪", action: #selector(toggleVisible), keyEquivalent: "")
        show.target = self
        show.state = settings.config.visible ? .on : .off
        menu.addItem(show)
        showItem = show

        let prefs = NSMenuItem(title: "设置…", action: #selector(showSettings), keyEquivalent: ",")
        prefs.target = self
        menu.addItem(prefs)

        let rescan = NSMenuItem(title: "重新检测 Dock", action: #selector(rescan), keyEquivalent: "r")
        rescan.target = self
        menu.addItem(rescan)

        let ax = NSMenuItem(title: "辅助功能权限…", action: #selector(openAccessibility), keyEquivalent: "")
        ax.target = self
        menu.addItem(ax)

        menu.addItem(.separator())

        let quit = NSMenuItem(title: "退出 SnowDock", action: #selector(quit), keyEquivalent: "q")
        quit.target = self
        menu.addItem(quit)

        item.menu = menu
        statusItem = item
        fitItem?.title = Self.fitTitle(monitor.snapshot)
    }

    private static func fitTitle(_ snapshot: DockSnapshot) -> String {
        switch snapshot.mode {
        case .accessibility: return "贴合：自动（辅助功能）"
        case .estimated: return "贴合：估算（建议授权）"
        case .hidden: return "Dock 当前隐藏"
        case .unsupported: return "贴合：不支持（仅底部 Dock）"
        case .occluded: return "窗口覆盖（仅 Dock 积雪）"
        }
    }

    @objc private func toggleVisible() {
        var c = settings.config
        c.visible.toggle()
        settings.config = c
    }

    @objc private func showSettings() {
        if settingsWC == nil {
            settingsWC = SettingsWindowController()
            settingsWC?.onRescan = { [weak self] in self?.monitor.refresh() }
            settingsWC?.onPermission = { [weak self] in self?.openAccessibility() }
        }
        settingsWC?.updateStatus(monitor.snapshot)
        settingsWC?.showWindow(nil)
        settingsWC?.window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func rescan() {
        monitor.refresh()
        overlay.redraw()
    }

    @objc private func openAccessibility() {
        monitor.requestAccessibilityPromptIfNeeded()
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    @objc private func screenParametersChanged() {
        monitor.refresh()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showSettings()
        return true
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}
