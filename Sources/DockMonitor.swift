import AppKit
import ApplicationServices

final class DockMonitor {
    private(set) var snapshot = DockSnapshot(layout: nil, mode: .estimated, message: "正在检测 Dock…")
    var onChange: ((DockSnapshot) -> Void)?

    private var timer: Timer?
    private var lastTrusted = false
    private var promptRequested = false
    private var lastKey: String = ""

    func start() {
        refresh()
        let t = Timer(timeInterval: 0.35, repeats: true) { [weak self] _ in self?.refresh() }
        RunLoop.main.add(t, forMode: .common)
        timer = t
        lastTrusted = AXIsProcessTrusted()
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    func refresh() {
        let snap = compute()
        let key = signature(snap)
        snapshot = snap
        if key != lastKey {
            lastKey = key
            onChange?(snap)
        }
    }

    /// 只会在本次启动里弹一次系统授权提示
    func requestAccessibilityPromptIfNeeded() {
        guard !promptRequested else { return }
        promptRequested = true
        UserDefaults.standard.set(true, forKey: "didPromptAX")
        let opts: [String: Any] = [
            kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true
        ]
        _ = AXIsProcessTrustedWithOptions(opts as CFDictionary)
    }

    private func signature(_ s: DockSnapshot) -> String {
        guard let l = s.layout else { return "\(s.mode)-nil" }
        let icons = l.iconRects.map { "\(Int($0.minX)),\(Int($0.width))" }.joined(separator: "|")
        return "\(s.mode)-\(Int(l.dockRect.minX)),\(Int(l.dockRect.width)),\(Int(l.dockRect.height))-\(icons)"
    }

    // MARK: - geometry

    private func compute() -> DockSnapshot {
        let screens = NSScreen.screens
        guard !screens.isEmpty else {
            return DockSnapshot(layout: nil, mode: .unsupported, message: "没有可用屏幕")
        }

        // 找到预留出 Dock 空间的那块屏幕
        var target: NSScreen?
        var bestInset: CGFloat = 0
        var sideDock = false
        for s in screens {
            let bottom = s.visibleFrame.minY - s.frame.minY
            let left = s.visibleFrame.minX - s.frame.minX
            let right = s.frame.maxX - s.visibleFrame.maxX
            if bottom > bestInset { bestInset = bottom; target = s }
            if left > 30 || right > 30 { sideDock = true }
        }

        let autohide = boolPref("autohide")

        if !isDockLayerVisible() {
            return DockSnapshot(layout: nil, mode: .hidden, message: "Dock 隐藏 · 雪已隐藏")
        }

        guard let screen = target, bestInset > 30 else {
            if sideDock {
                return DockSnapshot(layout: nil, mode: .unsupported, message: "测试版仅支持底部 Dock")
            }
            if autohide {
                return DockSnapshot(layout: nil, mode: .hidden, message: "Dock 已隐藏")
            }
            return DockSnapshot(layout: nil, mode: .unsupported, message: "未检测到 Dock 空间")
        }

        let dockH = bestInset
        let frame = screen.frame

        // 自动隐藏时，靠边缘才显示
        if autohide {
            let mouse = NSEvent.mouseLocation
            let near = mouse.y <= frame.minY + 4
            if !near {
                return DockSnapshot(layout: nil, mode: .hidden, message: "Dock 已隐藏")
            }
        }

        let ax = AXIsProcessTrusted() ? harvestAX(screen: screen, dockH: dockH) : nil

        var dockX: CGFloat
        var dockW: CGFloat
        var iconRects: [CGRect] = []
        var mode: DockFitMode = .estimated
        var message = "估算贴合 · 开启辅助功能可精确对齐"

        if let ax, let container = ax.container, container.width > 260 {
            dockX = container.minX
            dockW = container.width
            iconRects = ax.items
            mode = .accessibility
            message = "已精确贴合 Dock"
        } else if let ax, ax.items.count >= 2 {
            let maxH = ax.items.map { $0.height }.max() ?? 64
            let pad = max(6, min(22, (dockH - maxH) / 2))
            let minX = ax.items.map { $0.minX }.min()!
            let maxX = ax.items.map { $0.maxX }.max()!
            dockX = minX - pad
            dockW = (maxX - minX) + pad * 2
            iconRects = ax.items
            mode = .accessibility
            message = "已精确贴合 Dock"
        } else {
            let n = estimatedItemCount()
            let tile = min(60, max(44, dockH - 30))
            let gap = max(4, (tile * 0.08).rounded())
            let pad = max(8, (dockH - tile) / 2)
            dockW = CGFloat(n) * tile + CGFloat(n - 1) * gap + pad * 2 + 9
            let manual = AppSettings.shared.config
            if manual.manualWidth > 200 {
                dockW = min(CGFloat(manual.manualWidth), frame.width - 24)
            }
            dockW = min(dockW, frame.width - 24)
            dockX = frame.midX - dockW / 2 + CGFloat(manual.manualOffset)
            iconRects = fallbackIcons(count: n, tile: tile, gap: gap, pad: pad,
                                      dockX: dockX, dockW: dockW, dockH: dockH)
            if AXIsProcessTrusted() {
                message = "估算贴合 · 未读取到 Dock 元素"
            }
        }

        // clamp to screen
        dockX = max(frame.minX + 8, dockX)
        dockW = min(dockW, frame.maxX - 8 - dockX)
        if dockW < 100 { dockW = min(frame.width * 0.6, 800); dockX = frame.midX - dockW / 2 }

        let dockRect = CGRect(
            x: dockX - frame.minX,
            y: 0,
            width: dockW,
            height: dockH
        )
        let screenIcons = iconRects.map {
            CGRect(x: $0.minX - frame.minX, y: $0.minY - frame.minY,
                   width: $0.width, height: $0.height)
        }

        let layout = DockLayout(screenFrame: frame, dockRect: dockRect, iconRects: screenIcons)
        if isOccluded(layout, screen: screen) {
            return DockSnapshot(layout: layout, mode: .occluded, message: "窗口覆盖 · 仅保留 Dock 积雪")
        }
        return DockSnapshot(layout: layout, mode: mode, message: message)
    }

    // MARK: - Dock visibility

    /// 全屏 App / Dock 自动隐藏时，Dock 的 layer 20 窗口会变成 offscreen。
    private func isDockLayerVisible() -> Bool {
        guard let windows = CGWindowListCopyWindowInfo([.optionAll], kCGNullWindowID) as? [[String: Any]] else {
            return true
        }
        let dockPID = NSWorkspace.shared.runningApplications.first {
            $0.bundleIdentifier == "com.apple.dock"
        }?.processIdentifier ?? 0
        for w in windows {
            let pid = (w[kCGWindowOwnerPID as String] as? NSNumber)?.int32Value ?? 0
            guard pid == dockPID else { continue }
            let layer = (w[kCGWindowLayer as String] as? NSNumber)?.intValue ?? 0
            guard layer == 20 else { continue }
            let onscreen = (w[kCGWindowIsOnscreen as String] as? NSNumber)?.boolValue ?? false
            let alpha = (w[kCGWindowAlpha as String] as? NSNumber)?.doubleValue ?? 1
            return onscreen && alpha > 0.01
        }
        return false
    }

    // MARK: - occlusion

    /// 积雪区域（Dock 顶沿 + 上方飘雪带）被普通窗口或全屏 App 覆盖时隐藏
    private func isOccluded(_ layout: DockLayout, screen: NSScreen) -> Bool {
        guard let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] else {
            return false
        }
        let dock = layout.dockRect
        let area = CGRect(x: dock.minX - 24,
                          y: dock.maxY - 2,
                          width: dock.width + 48,
                          height: 140)
        let myPID = ProcessInfo.processInfo.processIdentifier
        let dockPID = NSWorkspace.shared.runningApplications.first {
            $0.bundleIdentifier == "com.apple.dock"
        }?.processIdentifier ?? 0
        let primaryTop = NSScreen.screens.first?.frame.maxY ?? screen.frame.maxY

        for w in windows {
            let pid = (w[kCGWindowOwnerPID as String] as? NSNumber)?.int32Value ?? 0
            if pid == myPID || pid == dockPID { continue }
            let layer = (w[kCGWindowLayer as String] as? NSNumber)?.intValue ?? 0
            if layer < 0 || layer >= 20 { continue }
            let alpha = (w[kCGWindowAlpha as String] as? NSNumber)?.doubleValue ?? 1
            if alpha < 0.02 { continue }
            guard let bounds = w[kCGWindowBounds as String] as? [String: Any],
                  let rect = CGRect(dictionaryRepresentation: bounds as CFDictionary) else { continue }
            let cocoa = CGRect(x: rect.minX - screen.frame.minX,
                               y: primaryTop - rect.maxY - screen.frame.minY,
                               width: rect.width, height: rect.height)
            if cocoa.intersects(area) { return true }
        }
        return false
    }

    // MARK: - Accessibility

    private struct AXHarvest {
        var items: [CGRect] = []
        var container: CGRect?
    }

    private func harvestAX(screen: NSScreen, dockH: CGFloat) -> AXHarvest? {
        guard let dockApp = NSWorkspace.shared.runningApplications.first(where: {
            $0.bundleIdentifier == "com.apple.dock"
        }) else { return nil }

        let root = AXUIElementCreateApplication(dockApp.processIdentifier)
        var items: [CGRect] = []
        var containers: [CGRect] = []
        walkAX(root, depth: 0, items: &items, containers: &containers)

        var unique: [CGRect] = []
        var seen = Set<String>()
        for r in items {
            let key = "\(Int(r.minX))-\(Int(r.minY))-\(Int(r.width))-\(Int(r.height))"
            if seen.insert(key).inserted { unique.append(r) }
        }
        unique.sort { $0.minX < $1.minX }
        guard !unique.isEmpty || !containers.isEmpty else { return nil }

        let container = containers
            .filter { $0.height > dockH * 0.55 && $0.height < dockH + 12 }
            .max { $0.width < $1.width }

        return AXHarvest(items: unique, container: container)
    }

    private func walkAX(_ el: AXUIElement, depth: Int,
                        items: inout [CGRect], containers: inout [CGRect]) {
        guard depth <= 7 else { return }
        if let r = axFrame(el) {
            let c = convertAX(r, screen: NSScreen.screens.first ?? NSScreen.main!)
            // 只看屏幕底部的元素
            if c.maxY < 300, c.maxY > -20, c.height > 4 {
                if c.width >= 18, c.width <= 220, c.height >= 18, c.height <= 220 {
                    items.append(c)
                }
                if c.width > 260, c.height >= 36, c.height <= 190,
                   c.width < (NSScreen.screens.first?.frame.width ?? 1728) * 0.97 {
                    containers.append(c)
                }
            }
        }
        if let children = axChildren(el) {
            for child in children.prefix(90) {
                walkAX(child, depth: depth + 1, items: &items, containers: &containers)
            }
        }
    }

    private func axFrame(_ el: AXUIElement) -> CGRect? {
        guard let pv = axCopy(el, "AXPosition"), let sv = axCopy(el, "AXSize") else { return nil }
        var p = CGPoint.zero
        var s = CGSize.zero
        guard CFGetTypeID(pv) == AXValueGetTypeID(), CFGetTypeID(sv) == AXValueGetTypeID() else { return nil }
        let okP = AXValueGetValue(pv as! AXValue, .cgPoint, &p)
        let okS = AXValueGetValue(sv as! AXValue, .cgSize, &s)
        guard okP, okS, s.width > 0, s.height > 0 else { return nil }
        return CGRect(origin: p, size: s)
    }

    private func axCopy(_ el: AXUIElement, _ attr: String) -> CFTypeRef? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(el, attr as CFString, &value) == .success else { return nil }
        return value
    }

    private func axChildren(_ el: AXUIElement) -> [AXUIElement]? {
        guard let value = axCopy(el, "AXChildren") else { return nil }
        return value as? [AXUIElement]
    }

    /// AX 使用左上角原点，转换为屏幕左下角原点
    private func convertAX(_ r: CGRect, screen: NSScreen) -> CGRect {
        let primaryTop = NSScreen.screens.first?.frame.maxY ?? screen.frame.maxY
        let y = primaryTop - r.maxY - screen.frame.minY
        return CGRect(x: r.minX - screen.frame.minX, y: y, width: r.width, height: r.height)
    }

    // MARK: - Dock preferences

    private func boolPref(_ key: String) -> Bool {
        let v = CFPreferencesCopyAppValue(key as CFString, "com.apple.dock" as CFString)
        if let n = v as? NSNumber { return n.boolValue }
        if let b = v as? Bool { return b }
        return false
    }

    private func tileSize(dockH: CGFloat) -> CGFloat {
        var tile: CGFloat = 64
        if let n = CFPreferencesCopyAppValue("tilesize" as CFString, "com.apple.dock" as CFString) as? NSNumber {
            tile = CGFloat(n.doubleValue)
        }
        return min(tile, max(32, dockH - 22))
    }

    private func estimatedItemCount() -> Int {
        var pinned = 0
        var pinnedIDs = Set<String>()
        if let apps = CFPreferencesCopyAppValue("persistent-apps" as CFString, "com.apple.dock" as CFString) as? [[String: Any]] {
            pinned += apps.count
            for app in apps {
                if let data = app["tile-data"] as? [String: Any],
                   let bid = data["bundle-identifier"] as? String {
                    pinnedIDs.insert(bid)
                }
            }
        }
        var others = 0
        if let list = CFPreferencesCopyAppValue("persistent-others" as CFString, "com.apple.dock" as CFString) as? [Any] {
            others = list.count
        }

        let runningExtra = NSWorkspace.shared.runningApplications.filter { app in
            guard app.activationPolicy == .regular, !app.isTerminated else { return false }
            guard let bid = app.bundleIdentifier else { return false }
            if bid == "com.shaozhemin.snowdock" { return false }
            return !pinnedIDs.contains(bid)
        }.count

        return max(6, pinned + others + runningExtra + 1 /* trash */ + 1 /* Launchpad */)
    }

    private func fallbackIcons(count: Int, tile: CGFloat, gap: CGFloat, pad: CGFloat,
                               dockX: CGFloat, dockW: CGFloat, dockH: CGFloat) -> [CGRect] {
        let frame = NSScreen.screens.first?.frame ?? .zero
        let total = CGFloat(count) * tile + CGFloat(max(0, count - 1)) * gap
        var x = dockX + (dockW - total) / 2
        let y = (dockH - tile) / 2
        var out: [CGRect] = []
        for _ in 0..<count {
            out.append(CGRect(x: x, y: y, width: tile, height: tile))
            x += tile + gap
        }
        _ = frame
        return out
    }
}
