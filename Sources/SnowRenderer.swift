import AppKit

struct SplitMix64: RandomNumberGenerator {
    private var state: UInt64
    init(seed: UInt64) { state = seed }
    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
}

private struct Drift {
    var nx: CGFloat
    var nw: CGFloat
    var amp: CGFloat
}

private struct IceSpec {
    var x: CGFloat
    var dip: CGFloat
    var len: CGFloat
    var w: CGFloat
}

private struct Flake {
    var x: CGFloat
    var y: CGFloat
    var r: CGFloat
    var speed: CGFloat
    var drift: CGFloat
    var alpha: CGFloat
}

final class SnowRenderer {
    private(set) var layout: DockLayout?
    private(set) var config: SnowConfig = AppSettings.shared.config

    private var drifts: [Drift] = []
    private var ices: [IceSpec] = []
    private var flakes: [Flake] = []
    private var sparkles: [(x: CGFloat, y: CGFloat, r: CGFloat)] = []

    private var lastWidth: CGFloat = 0
    private var lastAmount: Double = -1
    private var lastDensity: Double = -1
    private var lastShowSnowfall = true
    private var lastShowIcicles = true
    private var lastTime: CFTimeInterval = CACurrentMediaTime()

    private var staticImage: NSImage?
    private var staticRect: CGRect = .zero
    private var staticImageSize: CGSize = .zero
    private(set) var compact = false

    func setCompact(_ value: Bool) {
        guard value != compact else { return }
        compact = value
        staticImage = nil
    }

    func setLayout(_ newLayout: DockLayout?) {
        let changed = layout?.dockRect != newLayout?.dockRect
        layout = newLayout
        if changed { staticImage = nil }
        rebuildStaticIfNeeded(force: true)
    }

    func setConfig(_ newConfig: SnowConfig) {
        config = newConfig
        rebuildStaticIfNeeded(force: false)
    }

    func advance() {
        let now = CACurrentMediaTime()
        var dt = now - lastTime
        lastTime = now
        dt = min(dt, 0.12)
        guard config.showSnowfall, !flakes.isEmpty, let layout else { return }
        let dock = layout.dockRect
        let top = dock.maxY
        for i in flakes.indices {
            flakes[i].y -= flakes[i].speed * CGFloat(dt)
            flakes[i].x += (flakes[i].drift + CGFloat(config.wind) * 26) * CGFloat(dt)
            if flakes[i].y < top - 6 {
                flakes[i].y = top + 100 + CGFloat.random(in: 0...40)
                flakes[i].x = dock.minX + 10 + CGFloat.random(in: 0...(max(1, dock.width - 20)))
            }
            if flakes[i].x < dock.minX - 20 { flakes[i].x = dock.maxX + 10 }
            if flakes[i].x > dock.maxX + 20 { flakes[i].x = dock.minX - 10 }
        }
    }

    // MARK: - static geometry

    private func rebuildStaticIfNeeded(force: Bool) {
        guard let layout else {
            drifts = []; ices = []; flakes = []; staticImage = nil; return
        }
        let width = layout.dockRect.width
        let amount = config.amount
        guard force || abs(width - lastWidth) > 0.5 || abs(amount - lastAmount) > 0.001
                || config.showIcicles != lastShowIcicles else {
            if abs(config.snowfall - lastDensity) > 0.001 || config.showSnowfall != lastShowSnowfall {
                rebuildFlakes()
            }
            return
        }
        lastWidth = width
        lastAmount = amount

        var rng = SplitMix64(seed: 20261212)
        drifts = (0..<12).map { i in
            let big = i % 4 == 0
            return Drift(
                nx: CGFloat.random(in: 0...1, using: &rng),
                nw: CGFloat.random(in: big ? 0.04...0.09 : 0.018...0.055, using: &rng),
                amp: CGFloat.random(in: big ? 3.8...7.0 : 1.2...4.2, using: &rng) * CGFloat(amount)
            )
        }

        // icicles live between neighbouring icons
        var gapCenters: [CGFloat] = []
        let rects = layout.iconRects.filter { $0.width > 12 && $0.width < 200 }.sorted { $0.minX < $1.minX }
        if rects.count >= 2 {
            for i in 0..<(rects.count - 1) {
                let gap = rects[i + 1].minX - rects[i].maxX
                if gap > 2 && gap < 44 {
                    gapCenters.append((rects[i].maxX + rects[i + 1].minX) / 2)
                }
            }
        }
        if gapCenters.isEmpty {
            let n = max(3, Int(width / 170))
            for i in 1..<n {
                gapCenters.append(layout.dockRect.minX + width * CGFloat(i) / CGFloat(n))
            }
        }
        gapCenters.shuffle(using: &rng)
        let iceCount = min(config.showIcicles ? 6 : 0, gapCenters.count)
        ices = []
        for x in gapCenters.prefix(iceCount) {
            if x < layout.dockRect.minX + 35 || x > layout.dockRect.maxX - 35 { continue }
            let len = CGFloat.random(in: 11...26, using: &rng)
            ices.append(IceSpec(
                x: x,
                dip: CGFloat.random(in: 1.2...2.6, using: &rng) * CGFloat(amount),
                len: len,
                w: CGFloat.random(in: 1.8...2.9, using: &rng)
            ))
        }

        let s = CGFloat(max(0.3, min(1.5, amount)))
        sparkles = (0..<20).map { _ in
            let x = layout.dockRect.minX + CGFloat.random(in: 30...max(31, width - 30), using: &rng)
            let top = snowTop(x, layout.dockRect, s)
            let lip = snowLip(x, layout.dockRect, s)
            return (x: x,
                    y: top - CGFloat.random(in: 0.8...max(1.0, min(4, max(1.0, top - lip - 0.8))), using: &rng),
                    r: CGFloat.random(in: 0.4...0.95, using: &rng))
        }
        lastShowSnowfall = config.showSnowfall
        lastShowIcicles = config.showIcicles
        staticImage = nil
        rebuildFlakes()
    }

    private func rebuildFlakes() {
        lastDensity = config.snowfall
        lastShowSnowfall = config.showSnowfall
        lastShowIcicles = config.showIcicles
        guard let layout, config.showSnowfall else { flakes = []; return }
        let dock = layout.dockRect
        let top = dock.maxY
        let density = max(0, min(1, config.snowfall))
        let count = Int(CGFloat(density) * 150 * min(1.3, dock.width / 1000) + 12)
        var rng = SplitMix64(seed: 7712345)
        flakes = (0..<count).map { _ in
            let big = Bool.random(using: &rng) && rng.next() % 5 == 0
            return Flake(
                x: dock.minX + CGFloat.random(in: 8...max(9, dock.width - 8), using: &rng),
                y: top + CGFloat.random(in: -4...120, using: &rng),
                r: big ? CGFloat.random(in: 2.8...4.6, using: &rng) : CGFloat.random(in: 0.7...2.1, using: &rng),
                speed: CGFloat.random(in: 11...34, using: &rng) * (big ? 0.7 : 1.0),
                drift: CGFloat.random(in: -5...5, using: &rng),
                alpha: big ? CGFloat.random(in: 0.12...0.26, using: &rng) : CGFloat.random(in: 0.35...0.9, using: &rng)
            )
        }
    }

    // MARK: - shape maths

    private func snowTop(_ x: CGFloat, _ dock: CGRect, _ s: CGFloat) -> CGFloat {
        if compact {
            let dx = x - dock.minX
            return dock.maxY - 0.6 + 0.35 * sin(dx * 0.05 + 1.2)
        }
        var y = dock.maxY + 11.5 * s
        let dx = x - dock.minX
        y += 1.6 * s * sin(dx * 0.018 + 1.3)
        y += 0.8 * s * sin(dx * 0.047 + 3.7)
        for d in drifts {
            let cx = dock.minX + d.nx * dock.width
            let w = max(14, d.nw * dock.width)
            let t = (x - cx) / w
            y += d.amp * exp(-t * t)
        }
        return min(y, dock.maxY + 22 * s)
    }

    private func snowLip(_ x: CGFloat, _ dock: CGRect, _ s: CGFloat) -> CGFloat {
        let dx = x - dock.minX
        var y: CGFloat
        if compact {
            y = dock.maxY - (7.0 + 6.0 * s)
            y += 0.8 * s * sin(dx * 0.024 + 2.1)
            y += 0.35 * sin(dx * 0.071 + 0.6)
        } else {
            y = dock.maxY - 4.2 * s
            y += 0.9 * s * sin(dx * 0.024 + 2.1)
        }
        for ice in ices {
            let t = (x - ice.x) / 6.5
            y -= ice.dip * exp(-t * t)
        }
        return y
    }

    private var endInset: CGFloat { 18 }

    /// 雪面的上沿 y 坐标（供小兔子站立）
    func snowSurfaceY(at x: CGFloat) -> CGFloat? {
        guard let dock = layout?.dockRect else { return nil }
        guard x > dock.minX, x < dock.maxX else { return nil }
        let s = CGFloat(max(0.3, min(1.5, config.amount)))
        let mid = compact ? dock.maxY - 6.5 : dock.maxY + 0.5
        let t = taper(x, dock)
        return mid + (snowTop(x, dock, s) - mid) * t
    }

    private func taper(_ x: CGFloat, _ dock: CGRect) -> CGFloat {
        let x0 = dock.minX + endInset
        let x1 = dock.maxX - endInset
        let edge = min(x - x0, x1 - x)
        let t = max(0, min(1, edge / 26))
        return pow(t, 0.55)
    }

    // MARK: - drawing

    func draw(in ctx: CGContext, bounds: CGRect) {
        guard layout != nil else { return }
        drawStatic(in: ctx, bounds: bounds)
        if config.showSnowfall { drawFlakes(in: ctx) }
    }

    func drawStatic(in ctx: CGContext, bounds: CGRect) {
        guard layout != nil else { return }
        ensureStaticImage(bounds: bounds)
        if let image = staticImage {
            image.draw(in: staticRect, from: .zero, operation: .sourceOver, fraction: 1)
        } else {
            drawSnow(in: ctx, bounds: bounds)
        }
    }

    private func ensureStaticImage(bounds: CGRect) {
        guard staticImage == nil, let layout else { return }
        let dock = layout.dockRect
        let margin: CGFloat = 50
        let x = max(bounds.minX, dock.minX - margin)
        let width = min(bounds.maxX - x, dock.width + margin * 2)
        let rect = CGRect(x: x, y: bounds.minY,
                          width: max(1, width),
                          height: min(bounds.height, dock.maxY + 80))
        let scale: CGFloat = 2

        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: Int(rect.width * scale),
            pixelsHigh: Int(rect.height * scale),
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        ) else { return }
        rep.size = rect.size

        NSGraphicsContext.saveGraphicsState()
        guard let nsctx = NSGraphicsContext(bitmapImageRep: rep) else {
            NSGraphicsContext.restoreGraphicsState()
            return
        }
        NSGraphicsContext.current = nsctx
        let cg = nsctx.cgContext
        cg.translateBy(x: -rect.minX, y: -rect.minY)
        drawSnow(in: cg, bounds: bounds)
        NSGraphicsContext.restoreGraphicsState()

        let image = NSImage(size: rect.size)
        image.addRepresentation(rep)
        staticImage = image
        staticRect = rect
        staticImageSize = rect.size
    }

    private func drawSnow(in ctx: CGContext, bounds: CGRect) {
        guard let layout else { return }
        let dock = layout.dockRect
        let s = CGFloat(max(0.3, min(1.5, config.amount)))

        ctx.saveGState()
        ctx.setAllowsAntialiasing(true)
        ctx.setShouldAntialias(true)
        if compact {
            // 只画在 Dock 圆角内部，保证不会出现在上方窗口上
            let clip = CGPath(roundedRect: dock, cornerWidth: 26, cornerHeight: 26, transform: nil)
            ctx.addPath(clip)
            ctx.clip()
        }

        let x0 = dock.minX + endInset
        let x1 = dock.maxX - endInset
        let step: CGFloat = max(1.2, dock.width / 900)

        var topPts: [CGPoint] = []
        var botPts: [CGPoint] = []
        var x = x0
        while x <= x1 {
            let t = taper(x, dock)
            let mid = compact ? dock.maxY - 6.5 : dock.maxY + 0.5
            let top = mid + (snowTop(x, dock, s) - mid) * t
            let bot = mid + (snowLip(x, dock, s) - mid) * t
            topPts.append(CGPoint(x: x, y: top))
            botPts.append(CGPoint(x: x, y: bot))
            x += step
        }
        guard topPts.count > 2, botPts.count > 2 else { ctx.restoreGState(); return }

        let path = CGMutablePath()
        path.move(to: topPts[0])
        for p in topPts.dropFirst() { path.addLine(to: p) }
        for p in botPts.reversed() { path.addLine(to: p) }
        path.closeSubpath()

        // soft shadow onto the dock glass
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 6,
                      color: NSColor.black.withAlphaComponent(0.46).cgColor)
        ctx.addPath(path)
        ctx.setFillColor(NSColor.white.withAlphaComponent(0.97).cgColor)
        ctx.fillPath()
        ctx.restoreGState()

        // snow body gradient
        ctx.saveGState()
        ctx.addPath(path)
        ctx.clip()
        let colors = [
            NSColor(calibratedWhite: 1.0, alpha: 1).cgColor,
            NSColor(calibratedRed: 0.955, green: 0.975, blue: 0.995, alpha: 1).cgColor,
            NSColor(calibratedRed: 0.84, green: 0.90, blue: 0.965, alpha: 1).cgColor
        ] as CFArray
        if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                 colors: colors, locations: [0, 0.55, 1]) {
            ctx.drawLinearGradient(grad,
                                   start: CGPoint(x: dock.midX, y: compact ? dock.maxY - 0.4 : dock.maxY + 16 * s),
                                   end: CGPoint(x: dock.midX, y: compact ? dock.maxY - 16 : dock.maxY - 6 * s),
                                   options: [])
        }
        ctx.restoreGState()

        // top highlight
        let topLine = CGMutablePath()
        topLine.move(to: topPts[0])
        for p in topPts.dropFirst() { topLine.addLine(to: p) }
        ctx.addPath(topLine)
        ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.95).cgColor)
        ctx.setLineWidth(1.25)
        ctx.setLineCap(.round)
        ctx.strokePath()

        // icicles
        for ice in ices {
            drawIcicle(ctx, at: ice, dock: dock, s: s)
        }

        // front lip highlight + contact line
        let lipLine = CGMutablePath()
        lipLine.move(to: botPts[0])
        for p in botPts.dropFirst() { lipLine.addLine(to: p) }
        ctx.addPath(lipLine)
        ctx.setStrokeColor(NSColor(calibratedWhite: 1, alpha: 0.82).cgColor)
        ctx.setLineWidth(1.1)
        ctx.strokePath()

        ctx.addPath(lipLine)
        ctx.setStrokeColor(NSColor(calibratedRed: 0.24, green: 0.34, blue: 0.45, alpha: 0.26).cgColor)
        ctx.setLineWidth(1.4)
        ctx.translateBy(x: 0, y: -1.2)
        ctx.strokePath()
        ctx.translateBy(x: 0, y: 1.2)

        if !compact {
            for p in sparkles {
                ctx.setFillColor(NSColor.white.withAlphaComponent(0.7).cgColor)
                ctx.fillEllipse(in: CGRect(x: p.x, y: p.y, width: p.r, height: p.r))
            }
        }

        ctx.restoreGState()
    }

    private func drawFlakes(in ctx: CGContext) {
        guard let layout else { return }
        let dock = layout.dockRect
        ctx.saveGState()
        for f in flakes {
            let fade = max(0, min(1, (f.y - (dock.maxY - 4)) / 22))
            guard fade > 0 else { continue }
            let alpha = f.alpha * fade
            if f.r > 2.8 {
                ctx.setFillColor(NSColor.white.withAlphaComponent(alpha * 0.55).cgColor)
                ctx.fillEllipse(in: CGRect(x: f.x - f.r * 1.8, y: f.y - f.r * 1.8,
                                           width: f.r * 3.6, height: f.r * 3.6))
            }
            ctx.setFillColor(NSColor.white.withAlphaComponent(alpha).cgColor)
            ctx.fillEllipse(in: CGRect(x: f.x - f.r, y: f.y - f.r,
                                       width: f.r * 2, height: f.r * 2))
        }
        ctx.restoreGState()
    }

    private func drawIcicle(_ ctx: CGContext, at ice: IceSpec, dock: CGRect, s: CGFloat) {
        let x = ice.x
        let y0 = snowLip(x, dock, s) - 0.5
        let len = ice.len * (0.9 + CGFloat(s) * 0.25)
        let w = ice.w
        let p = CGMutablePath()
        p.move(to: CGPoint(x: x - w, y: y0 + 1))
        p.addCurve(to: CGPoint(x: x - w * 0.1, y: y0 - len),
                   control1: CGPoint(x: x - w * 0.9, y: y0 - len * 0.35),
                   control2: CGPoint(x: x - w * 0.35, y: y0 - len * 0.72))
        p.addCurve(to: CGPoint(x: x + w, y: y0 + 1),
                   control1: CGPoint(x: x + w * 0.45, y: y0 - len * 0.7),
                   control2: CGPoint(x: x + w * 0.9, y: y0 - len * 0.3))
        p.closeSubpath()

        ctx.saveGState()
        ctx.addPath(p)
        ctx.setFillColor(NSColor(calibratedRed: 0.86, green: 0.94, blue: 1.0, alpha: 0.82).cgColor)
        ctx.fillPath()

        ctx.addPath(p)
        ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.65).cgColor)
        ctx.setLineWidth(0.7)
        ctx.strokePath()

        let hl = CGMutablePath()
        hl.move(to: CGPoint(x: x - w * 0.35, y: y0 - 1))
        hl.addCurve(to: CGPoint(x: x - w * 0.08, y: y0 - len + 1),
                    control1: CGPoint(x: x - w * 0.32, y: y0 - len * 0.35),
                    control2: CGPoint(x: x - w * 0.2, y: y0 - len * 0.7))
        ctx.addPath(hl)
        ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.75).cgColor)
        ctx.setLineWidth(0.8)
        ctx.strokePath()
        ctx.restoreGState()
    }
}
