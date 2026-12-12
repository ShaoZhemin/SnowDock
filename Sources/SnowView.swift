import AppKit
import QuartzCore

final class SnowView: NSView {
    private let renderer = SnowRenderer()
    private var emitter: CAEmitterLayer?
    private var smallCell: CAEmitterCell?
    private var bigCell: CAEmitterCell?
    private var flakeImage: CGImage?
    private var rabbitScene: SnowRabbitScene?
    private var paused = false

    var layout: DockLayout? {
        didSet {
            renderer.setLayout(layout)
            needsDisplay = true
            updateEmitter()
            updateRabbit()
        }
    }

    var config: SnowConfig {
        get { renderer.config }
        set {
            let previous = renderer.config
            renderer.setConfig(newValue)
            needsDisplay = true
            if !compact && newValue.showSnowfall && !previous.showSnowfall {
                restartSnowfall()
            } else {
                updateEmitter()
            }
            updateRabbit()
        }
    }

    /// 有窗口覆盖 Dock 上方时只画 Dock 内部的一条薄雪，避免雪出现在窗口上
    var compact: Bool = false {
        didSet {
            guard compact != oldValue else { return }
            renderer.setCompact(compact)
            needsDisplay = true
            if !compact && renderer.config.showSnowfall {
                restartSnowfall()
            } else {
                updateEmitter()
            }
            updateRabbit()
        }
    }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.backgroundColor = NSColor.clear.cgColor
        layer?.masksToBounds = false
        flakeImage = Self.makeFlakeImage()
        setupEmitter()
        setupRabbit()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override var isOpaque: Bool { false }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        setPaused(window == nil)
        updateEmitter()
        updateRabbit()
    }

    func setPaused(_ paused: Bool) {
        self.paused = paused
        emitter?.speed = paused ? 0 : 1
        updateRabbit()
    }

    /// 重新开始飘雪。窗口长时间隐藏后 CAEmitter 会把错过的雪一次性补发，
    /// 重建发射器可以避免这种“突然暴雪”。
    func restartSnowfall() {
        emitter?.removeFromSuperlayer()
        emitter = nil
        smallCell = nil
        bigCell = nil
        setupEmitter()
        setPaused(false)
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        renderer.drawStatic(in: ctx, bounds: bounds)
    }

    // MARK: - snowfall

    private func setupEmitter() {
        guard let layer else { return }
        let e = CAEmitterLayer()
        e.emitterShape = .rectangle
        e.emitterMode = .volume
        e.renderMode = .unordered
        e.birthRate = 1
        e.zPosition = 1
        e.beginTime = CACurrentMediaTime()
        layer.addSublayer(e)
        emitter = e

        let small = makeCell(big: false)
        let big = makeCell(big: true)
        smallCell = small
        bigCell = big
        e.emitterCells = [small, big]
        updateEmitter()
    }

    private func makeCell(big: Bool) -> CAEmitterCell {
        let cell = CAEmitterCell()
        cell.contents = flakeImage
        cell.color = NSColor.white.cgColor
        cell.birthRate = big ? 1.6 : 26
        cell.lifetime = 5
        cell.velocity = big ? 16 : 20
        cell.velocityRange = big ? 6 : 10
        cell.emissionLongitude = -.pi / 2
        cell.emissionRange = 0.06
        cell.yAcceleration = big ? -1.5 : -2
        cell.scale = big ? 0.18 : 0.085
        cell.scaleRange = big ? 0.05 : 0.018
        cell.alphaRange = 0.35
        cell.alphaSpeed = -0.15
        cell.spin = 0
        cell.spinRange = 0
        return cell
    }

    private func updateEmitter() {
        guard let e = emitter else { return }
        e.frame = bounds
        if let host = layer, e.superlayer !== host {
            host.addSublayer(e)
            }
        guard let dock = layout?.dockRect else {
            e.birthRate = 0
            return
        }
        e.birthRate = (config.showSnowfall && !compact) ? 1 : 0
        e.isHidden = compact || !config.showSnowfall
        e.emitterPosition = CGPoint(x: dock.midX, y: dock.maxY + 120)
        e.emitterSize = CGSize(width: max(20, dock.width - 24), height: 2)
        let density = max(0, min(1, config.snowfall))
        let wind = CGFloat(config.wind * 9)
        smallCell?.birthRate = Float(8 + 27 * density)
        bigCell?.birthRate = Float(0.3 + 1.85 * density)
        smallCell?.xAcceleration = wind
        bigCell?.xAcceleration = wind
    }

    private func setupRabbit() {
        guard let layer else { return }
        rabbitScene = SnowRabbitScene(hostLayer: layer)
    }

    private func updateRabbit() {
        guard let scene = rabbitScene, let layout else {
            rabbitScene?.setActive(false)
            return
        }
        scene.update(dock: layout.dockRect, surface: { [weak self] x in
            self?.renderer.snowSurfaceY(at: x) ?? layout.dockRect.maxY
        })
        scene.setActive(!compact && !paused && config.showRabbit && window != nil)
    }

    private static func makeFlakeImage() -> CGImage? {
        let size = 32
        guard let ctx = CGContext(
            data: nil,
            width: size,
            height: size,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }
        let colors = [
            NSColor.white.cgColor,
            NSColor.white.cgColor,
            NSColor(calibratedRed: 0.90, green: 0.95, blue: 1.0, alpha: 0.88).cgColor,
            NSColor(calibratedRed: 0.64, green: 0.76, blue: 0.88, alpha: 0.42).cgColor,
            NSColor.clear.cgColor
        ] as CFArray
        if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                 colors: colors, locations: [0, 0.40, 0.70, 0.88, 1]) {
            ctx.drawRadialGradient(grad,
                                   startCenter: CGPoint(x: 16, y: 16), startRadius: 0,
                                   endCenter: CGPoint(x: 16, y: 16), endRadius: 15.5,
                                   options: [])
        }
        return ctx.makeImage()
    }
}
