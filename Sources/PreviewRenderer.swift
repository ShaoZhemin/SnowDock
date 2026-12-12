import AppKit

enum PreviewRenderer {
    static func render(to path: String) {
        let W: CGFloat = 1728
        let H: CGFloat = 1117

        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: Int(W * 2),
            pixelsHigh: Int(H * 2),
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        ) else { return }
        rep.size = NSSize(width: W, height: H)

        NSGraphicsContext.saveGraphicsState()
        guard let nsctx = NSGraphicsContext(bitmapImageRep: rep) else {
            NSGraphicsContext.restoreGraphicsState()
            return
        }
        NSGraphicsContext.current = nsctx
        let ctx = nsctx.cgContext
        ctx.setAllowsAntialiasing(true)

        // MARK: simulated winter wallpaper
        let skyColors = [
            NSColor(calibratedRed: 0.035, green: 0.06, blue: 0.10, alpha: 1).cgColor,
            NSColor(calibratedRed: 0.05, green: 0.10, blue: 0.16, alpha: 1).cgColor,
            NSColor(calibratedRed: 0.10, green: 0.19, blue: 0.24, alpha: 1).cgColor
        ] as CFArray
        if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                 colors: skyColors, locations: [0, 0.55, 1]) {
            ctx.drawLinearGradient(grad,
                                   start: CGPoint(x: 0, y: H),
                                   end: CGPoint(x: 0, y: 0),
                                   options: [])
        }

        // moon glow, top right
        if let glow = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                 colors: [
                                    NSColor(calibratedRed: 0.75, green: 0.85, blue: 0.95, alpha: 0.20).cgColor,
                                    NSColor(calibratedRed: 0.75, green: 0.85, blue: 0.95, alpha: 0).cgColor
                                 ] as CFArray, locations: [0, 1]) {
            ctx.saveGState()
            ctx.drawRadialGradient(glow,
                                   startCenter: CGPoint(x: 1290, y: 880), startRadius: 6,
                                   endCenter: CGPoint(x: 1290, y: 880), endRadius: 330,
                                   options: [])
            ctx.restoreGState()
        }
        ctx.setFillColor(NSColor(calibratedRed: 0.92, green: 0.96, blue: 1.0, alpha: 0.75).cgColor)
        ctx.fillEllipse(in: CGRect(x: 1270, y: 860, width: 40, height: 40))

        var rng = SplitMix64(seed: 99123)
        for _ in 0..<140 {
            let x = CGFloat.random(in: 0...W, using: &rng)
            let y = CGFloat.random(in: H * 0.32...H, using: &rng)
            let r = CGFloat.random(in: 0.4...1.3, using: &rng)
            ctx.setFillColor(NSColor.white.withAlphaComponent(CGFloat.random(in: 0.08...0.5, using: &rng)).cgColor)
            ctx.fillEllipse(in: CGRect(x: x, y: y, width: r, height: r))
        }

        // MARK: mock dock
        let count = 14
        let tile: CGFloat = 64
        let gap: CGFloat = 8
        let pad: CGFloat = 13
        let dockW = CGFloat(count) * tile + CGFloat(count - 1) * gap + pad * 2 + 4
        let dock = CGRect(x: (W - dockW) / 2, y: 0, width: dockW, height: 90)

        let dockPath = CGPath(roundedRect: dock, cornerWidth: 25, cornerHeight: 25, transform: nil)
        ctx.saveGState()
        ctx.addPath(dockPath)
        ctx.setFillColor(NSColor(calibratedWhite: 0.62, alpha: 0.22).cgColor)
        ctx.fillPath()
        ctx.addPath(dockPath)
        ctx.setStrokeColor(NSColor(calibratedWhite: 1.0, alpha: 0.22).cgColor)
        ctx.setLineWidth(1)
        ctx.strokePath()
        ctx.restoreGState()

        let colors: [NSColor] = [
            NSColor(calibratedRed: 0.20, green: 0.62, blue: 0.90, alpha: 1),
            NSColor(calibratedRed: 0.22, green: 0.55, blue: 0.95, alpha: 1),
            NSColor(calibratedRed: 0.16, green: 0.78, blue: 0.36, alpha: 1),
            NSColor(calibratedRed: 0.20, green: 0.60, blue: 0.95, alpha: 1),
            NSColor(calibratedWhite: 0.98, alpha: 1),
            NSColor(calibratedRed: 0.95, green: 0.20, blue: 0.35, alpha: 1),
            NSColor(calibratedWhite: 0.99, alpha: 1),
            NSColor(calibratedWhite: 0.10, alpha: 1),
            NSColor(calibratedWhite: 0.72, alpha: 1),
            NSColor(calibratedRed: 0.55, green: 0.35, blue: 0.85, alpha: 1),
            NSColor(calibratedRed: 0.95, green: 0.55, blue: 0.20, alpha: 1),
            NSColor(calibratedRed: 0.25, green: 0.75, blue: 0.75, alpha: 1),
            NSColor(calibratedRed: 0.85, green: 0.30, blue: 0.55, alpha: 1),
            NSColor(calibratedWhite: 0.80, alpha: 1)
        ]

        var icons: [CGRect] = []
        for i in 0..<count {
            let r = CGRect(x: dock.minX + pad + CGFloat(i) * (tile + gap),
                           y: (dock.height - tile) / 2, width: tile, height: tile)
            icons.append(r)
            let ip = CGPath(roundedRect: r, cornerWidth: 14, cornerHeight: 14, transform: nil)
            ctx.addPath(ip)
            ctx.setFillColor(colors[i % colors.count].cgColor)
            ctx.fillPath()
            ctx.addPath(ip)
            ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.14).cgColor)
            ctx.setLineWidth(1)
            ctx.strokePath()
            ctx.setFillColor(NSColor.white.withAlphaComponent(0.62).cgColor)
            let glyph = r.insetBy(dx: 19, dy: 19)
            ctx.fillEllipse(in: glyph)
        }

        // MARK: thin snow layer
        let layout = DockLayout(screenFrame: CGRect(x: 0, y: 0, width: W, height: H),
                                dockRect: dock,
                                iconRects: icons)
        let renderer = SnowRenderer()
        renderer.setConfig(AppSettings.shared.config)
        renderer.setLayout(layout)
        renderer.draw(in: ctx, bounds: CGRect(x: 0, y: 0, width: W, height: H))

        NSGraphicsContext.restoreGraphicsState()
        guard let data = rep.representation(using: .png, properties: [:]) else { return }
        do {
            try data.write(to: URL(fileURLWithPath: path))
        } catch {
            FileHandle.standardError.write(Data("preview failed: \(error)\n".utf8))
        }
    }
}
