import AppKit
import QuartzCore

// MARK: - Art

private enum RabbitArt {
    // 兔子和萝卜一样大
    static let RabbitSize = CGSize(width: 26, height: 30)
    static let CarrotSize = CGSize(width: 26, height: 30)
    static let ShadowSize = CGSize(width: 18, height: 5)

    static let rabbitImage = make(RabbitSize) { _ in drawRabbit() }
    static let carrotImage = make(CarrotSize) { _ in drawCarrot() }
    static let shadowImage = make(ShadowSize) { rect in drawShadow(rect) }

    private static let outlineColor = NSColor(calibratedRed: 0.44, green: 0.55, blue: 0.65, alpha: 0.9)
    private static let fur = NSColor(calibratedRed: 0.97, green: 0.985, blue: 1.0, alpha: 1)
    private static let shade = NSColor(calibratedRed: 0.89, green: 0.94, blue: 0.99, alpha: 1)

    private static func make(_ size: CGSize, draw: @escaping (CGRect) -> Void) -> NSImage {
        let scale: CGFloat = 2
        let pxW = Int(size.width * scale)
        let pxH = Int(size.height * scale)
        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: pxW,
            pixelsHigh: pxH,
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        ) else { return NSImage(size: size) }
        rep.size = size
        let image = NSImage(size: size)
        image.addRepresentation(rep)

        NSGraphicsContext.saveGraphicsState()
        if let context = NSGraphicsContext(bitmapImageRep: rep) {
            NSGraphicsContext.current = context
            draw(CGRect(origin: .zero, size: size))
        }
        NSGraphicsContext.restoreGraphicsState()
        return image
    }

    /// 旋转过的椭圆（耳朵用）
    private static func rotatedOval(center: CGPoint, size: CGSize, degrees: CGFloat) -> NSBezierPath {
        let path = NSBezierPath(ovalIn: CGRect(x: center.x - size.width / 2,
                                               y: center.y - size.height / 2,
                                               width: size.width,
                                               height: size.height))
        var t = AffineTransform(translationByX: center.x, byY: center.y)
        t.rotate(byDegrees: degrees)
        t.translate(x: -center.x, y: -center.y)
        path.transform(using: t)
        return path
    }

    private static func drawRabbit() {
        // 所有部件先描边、再统一填色，只留下外轮廓，看起来是一整只
        let tail = NSBezierPath(ovalIn: CGRect(x: 1.6, y: 8.0, width: 6.4, height: 6.4))
        let body = NSBezierPath(ovalIn: CGRect(x: 4.6, y: 2.0, width: 15.6, height: 16.8))
        let backEar = rotatedOval(center: CGPoint(x: 11.6, y: 24.3),
                                  size: CGSize(width: 4.4, height: 10.4),
                                  degrees: -10)
        let frontEar = rotatedOval(center: CGPoint(x: 16.6, y: 24.6),
                                   size: CGSize(width: 4.6, height: 10.6),
                                   degrees: 5)
        let hindFoot = NSBezierPath(ovalIn: CGRect(x: 5.0, y: 0.1, width: 8.4, height: 5.2))
        let frontFoot = NSBezierPath(ovalIn: CGRect(x: 13.4, y: 0.1, width: 7.0, height: 4.6))
        let head = NSBezierPath(ovalIn: CGRect(x: 10.8, y: 9.6, width: 13.4, height: 12.8))

        let pieces = [tail, body, backEar, frontEar, hindFoot, frontFoot, head]

        outlineColor.setStroke()
        for piece in pieces {
            piece.lineWidth = 1.4
            piece.stroke()
        }
        fur.setFill()
        for piece in pieces {
            piece.fill()
        }

        // 内耳
        let innerEar = rotatedOval(center: CGPoint(x: 16.8, y: 24.6),
                                   size: CGSize(width: 2.0, height: 6.4),
                                   degrees: 5)
        NSColor(calibratedRed: 0.96, green: 0.73, blue: 0.79, alpha: 1).setFill()
        innerEar.fill()

        // 肚子提亮一点点（没有描边，不破坏一体感）
        let belly = NSBezierPath(ovalIn: CGRect(x: 7.4, y: 3.4, width: 9.2, height: 8.0))
        NSColor(calibratedRed: 0.995, green: 1.0, blue: 1.0, alpha: 0.9).setFill()
        belly.fill()

        // 眼睛
        let eye = NSBezierPath(ovalIn: CGRect(x: 20.9, y: 15.8, width: 1.8, height: 2.0))
        NSColor(calibratedRed: 0.14, green: 0.2, blue: 0.27, alpha: 1).setFill()
        eye.fill()
        let glint = NSBezierPath(ovalIn: CGRect(x: 21.35, y: 16.8, width: 0.6, height: 0.6))
        NSColor.white.withAlphaComponent(0.9).setFill()
        glint.fill()

        // 鼻子
        let nose = NSBezierPath(ovalIn: CGRect(x: 23.3, y: 13.0, width: 1.8, height: 1.5))
        NSColor(calibratedRed: 0.9, green: 0.48, blue: 0.57, alpha: 1).setFill()
        nose.fill()

        // 嘴和胡须
        let faceLines = NSBezierPath()
        faceLines.move(to: CGPoint(x: 23.9, y: 12.9))
        faceLines.curve(to: CGPoint(x: 22.6, y: 11.6),
                        controlPoint1: CGPoint(x: 23.7, y: 12.3),
                        controlPoint2: CGPoint(x: 23.2, y: 11.8))
        faceLines.move(to: CGPoint(x: 24.2, y: 13.4))
        faceLines.line(to: CGPoint(x: 25.8, y: 13.9))
        faceLines.move(to: CGPoint(x: 24.0, y: 12.8))
        faceLines.line(to: CGPoint(x: 25.6, y: 12.1))
        NSColor(calibratedRed: 0.38, green: 0.47, blue: 0.56, alpha: 0.55).setStroke()
        faceLines.lineWidth = 0.4
        faceLines.stroke()

        // 腮红
        let blush = NSBezierPath(ovalIn: CGRect(x: 21.7, y: 12.7, width: 2.3, height: 1.2))
        NSColor(calibratedRed: 0.96, green: 0.69, blue: 0.73, alpha: 0.35).setFill()
        blush.fill()
    }

    private static func drawCarrot() {
        let orange = NSColor(calibratedRed: 1.0, green: 0.55, blue: 0.20, alpha: 1)
        let orangeDark = NSColor(calibratedRed: 0.79, green: 0.37, blue: 0.10, alpha: 1)
        let green = NSColor(calibratedRed: 0.36, green: 0.72, blue: 0.40, alpha: 1)
        let greenDark = NSColor(calibratedRed: 0.24, green: 0.55, blue: 0.29, alpha: 1)

        // 圆润的萝卜身体
        let root = NSBezierPath()
        root.move(to: CGPoint(x: 8.0, y: 21.2))
        root.curve(to: CGPoint(x: 4.8, y: 12.0),
                   controlPoint1: CGPoint(x: 6.4, y: 18.4),
                   controlPoint2: CGPoint(x: 4.8, y: 15.0))
        root.curve(to: CGPoint(x: 13.0, y: 2.6),
                   controlPoint1: CGPoint(x: 4.8, y: 7.0),
                   controlPoint2: CGPoint(x: 8.4, y: 2.8))
        root.curve(to: CGPoint(x: 21.2, y: 12.0),
                   controlPoint1: CGPoint(x: 17.6, y: 2.8),
                   controlPoint2: CGPoint(x: 21.2, y: 7.0))
        root.curve(to: CGPoint(x: 18.0, y: 21.2),
                   controlPoint1: CGPoint(x: 21.2, y: 15.0),
                   controlPoint2: CGPoint(x: 19.6, y: 18.4))
        root.close()

        outlineColor.setStroke()
        orange.setFill()
        root.lineWidth = 1.1
        root.fill()
        root.stroke()

        // 高光和纹理
        let shine = NSBezierPath()
        shine.move(to: CGPoint(x: 9.2, y: 18.8))
        shine.curve(to: CGPoint(x: 8.6, y: 9.4),
                    controlPoint1: CGPoint(x: 8.6, y: 15.6),
                    controlPoint2: CGPoint(x: 8.3, y: 12.4))
        NSColor.white.withAlphaComponent(0.4).setStroke()
        shine.lineWidth = 1.0
        shine.lineCapStyle = .round
        shine.stroke()

        for y in [15.0, 11.2, 7.6] {
            let arc = NSBezierPath()
            arc.move(to: CGPoint(x: 11.4, y: y))
            arc.curve(to: CGPoint(x: 15.0, y: y - 0.7),
                      controlPoint1: CGPoint(x: 12.5, y: y - 0.5),
                      controlPoint2: CGPoint(x: 13.8, y: y - 0.8))
            orangeDark.withAlphaComponent(0.35).setStroke()
            arc.lineWidth = 0.45
            arc.stroke()
        }

        // 圆润的叶子
        let leaves: [(CGPoint, CGSize, CGFloat)] = [
            (CGPoint(x: 9.6, y: 24.9), CGSize(width: 4.6, height: 7.8), -34),
            (CGPoint(x: 13.4, y: 26.0), CGSize(width: 4.4, height: 8.4), 2),
            (CGPoint(x: 17.2, y: 24.9), CGSize(width: 4.6, height: 7.8), 32)
        ]
        for (center, size, angle) in leaves {
            let leaf = rotatedOval(center: center, size: size, degrees: angle)
            green.setFill()
            greenDark.setStroke()
            leaf.lineWidth = 0.7
            leaf.fill()
            leaf.stroke()
        }

        // 叶子和萝卜之间的小连接
        let stem = NSBezierPath()
        stem.move(to: CGPoint(x: 13.0, y: 21.0))
        stem.line(to: CGPoint(x: 13.0, y: 23.4))
        greenDark.setStroke()
        stem.lineWidth = 1.1
        stem.stroke()
    }

    private static func drawShadow(_ rect: CGRect) {
        let colors = [
            NSColor(calibratedWhite: 0.06, alpha: 0.32).cgColor,
            NSColor(calibratedWhite: 0.06, alpha: 0.14).cgColor,
            NSColor(calibratedWhite: 0.06, alpha: 0).cgColor
        ] as CFArray
        if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                 colors: colors, locations: [0, 0.6, 1]),
           let ctx = NSGraphicsContext.current?.cgContext {
            let center = CGPoint(x: rect.midX, y: rect.midY)
            ctx.drawRadialGradient(grad,
                                   startCenter: center, startRadius: 0,
                                   endCenter: center, endRadius: rect.width * 0.5,
                                   options: [])
        }
    }
}

// MARK: - Scene

final class SnowRabbitScene {
    private enum State { case idle, waiting, hopping }

    private let hostLayer: CALayer
    private let rabbitLayer = CALayer()
    private let shadowLayer = CALayer()
    private let carrotLayer = CALayer()

    private var timer: Timer?
    private var generation = 0
    private var active = false
    private var dock: CGRect = .zero
    private var surface: ((CGFloat) -> CGFloat)?
    private var range: ClosedRange<CGFloat> = 0...0
    private var rabbitX: CGFloat = 0
    private var carrotX: CGFloat = 0
    private var facingRight = true
    private var state: State = .idle

    init(hostLayer: CALayer) {
        self.hostLayer = hostLayer
        setupLayers()
    }

    // MARK: layers

    private func setupLayers() {
        rabbitLayer.contents = RabbitArt.rabbitImage
        rabbitLayer.bounds = CGRect(origin: .zero, size: RabbitArt.RabbitSize)
        rabbitLayer.anchorPoint = CGPoint(x: 0.5, y: 0)
        rabbitLayer.contentsScale = 2
        rabbitLayer.contentsGravity = .resize
        rabbitLayer.zPosition = 4
        rabbitLayer.isHidden = true
        rabbitLayer.actions = noActions()

        carrotLayer.contents = RabbitArt.carrotImage
        carrotLayer.bounds = CGRect(origin: .zero, size: RabbitArt.CarrotSize)
        carrotLayer.anchorPoint = CGPoint(x: 0.5, y: 0)
        carrotLayer.contentsScale = 2
        carrotLayer.contentsGravity = .resize
        carrotLayer.zPosition = 3
        carrotLayer.opacity = 0
        carrotLayer.isHidden = true
        carrotLayer.actions = noActions()

        shadowLayer.contents = RabbitArt.shadowImage
        shadowLayer.bounds = CGRect(origin: .zero, size: RabbitArt.ShadowSize)
        shadowLayer.anchorPoint = CGPoint(x: 0.5, y: 0.5)
        shadowLayer.contentsScale = 2
        shadowLayer.zPosition = 2
        shadowLayer.opacity = 0
        shadowLayer.isHidden = true
        shadowLayer.actions = noActions()

        hostLayer.addSublayer(shadowLayer)
        hostLayer.addSublayer(carrotLayer)
        hostLayer.addSublayer(rabbitLayer)
    }

    private func noActions() -> [String: CAAction] {
        var actions: [String: CAAction] = [:]
        for key in ["position", "transform", "opacity", "contents", "bounds", "isHidden"] {
            actions[key] = NSNull()
        }
        return actions
    }

    // MARK: lifecycle

    func update(dock newDock: CGRect, surface newSurface: @escaping (CGFloat) -> CGFloat) {
        let dockChanged = newDock != dock
        dock = newDock
        surface = newSurface

        let inset = min(64, max(24, newDock.width * 0.08))
        let low = newDock.minX + inset
        let high = newDock.maxX - inset
        if high > low {
            range = low...high
        } else {
            let c = newDock.midX
            range = (c - 1)...(c + 1)
        }

        guard active else { return }
        if dockChanged {
            restartCycle()
        } else if state == .idle {
            rabbitX = min(max(rabbitX, range.lowerBound), range.upperBound)
            positionRabbit()
        }
    }

    func setActive(_ value: Bool) {
        guard value != active else { return }
        active = value
        if value {
            rabbitLayer.isHidden = false
            shadowLayer.isHidden = false
            restartCycle()
        } else {
            stop()
        }
    }

    private func stop() {
        generation &+= 1
        timer?.invalidate()
        timer = nil
        rabbitLayer.removeAllAnimations()
        shadowLayer.removeAllAnimations()
        carrotLayer.removeAllAnimations()
        rabbitLayer.isHidden = true
        shadowLayer.isHidden = true
        carrotLayer.isHidden = true
        carrotLayer.opacity = 0
        state = .idle
    }

    private func restartCycle() {
        guard active, range.upperBound > range.lowerBound else { return }
        generation &+= 1
        timer?.invalidate()
        timer = nil
        rabbitLayer.removeAllAnimations()
        shadowLayer.removeAllAnimations()
        carrotLayer.removeAllAnimations()
        carrotLayer.isHidden = true
        carrotLayer.opacity = 0
        state = .idle
        rabbitX = CGFloat.random(in: range)
        carrotX = rabbitX
        rabbitLayer.isHidden = false
        shadowLayer.isHidden = false
        shadowLayer.opacity = 0.55
        shadowLayer.transform = CATransform3DIdentity
        withoutActions {
            positionRabbit()
        }
        schedule(after: Double.random(in: 1.3...2.3)) { [weak self] in
            self?.spawnCarrot()
        }
    }

    private func schedule(after delay: TimeInterval, _ block: @escaping () -> Void) {
        timer?.invalidate()
        let g = generation
        let t = Timer(timeInterval: max(0.05, delay), repeats: false) { [weak self] _ in
            guard let self, self.active, self.generation == g else { return }
            block()
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    // MARK: cycle

    private func spawnCarrot() {
        guard active, range.upperBound > range.lowerBound else { return }

        // 萝卜出现在兔子附近，但不在脚下，跳几下就能到
        let direction: CGFloat = Bool.random() ? 1 : -1
        let wanted = rabbitX + direction * CGFloat.random(in: 95...290)
        var x = wanted
        if x < range.lowerBound || x > range.upperBound {
            x = rabbitX - direction * CGFloat.random(in: 95...290)
        }
        x = min(max(x, range.lowerBound), range.upperBound)
        if abs(x - rabbitX) < 70 {
            x = (rabbitX - range.lowerBound) > (range.upperBound - rabbitX)
                ? range.lowerBound : range.upperBound
        }

        carrotX = x
        let y = (surface?(x) ?? dock.maxY) + 0.6

        carrotLayer.isHidden = false
        carrotLayer.opacity = 1
        carrotLayer.transform = CATransform3DIdentity
        withoutActions {
            carrotLayer.position = CGPoint(x: x, y: y)
            rabbitLayer.position = CGPoint(x: rabbitX, y: (surface?(rabbitX) ?? dock.maxY) + 0.8)
        }

        let pop = CAKeyframeAnimation(keyPath: "transform.scale")
        pop.values = [0.2, 1.07, 1.0]
        pop.keyTimes = [0, 0.65, 1]
        pop.duration = 0.38
        pop.timingFunction = CAMediaTimingFunction(name: .easeOut)
        carrotLayer.add(pop, forKey: "carrot.pop")
        let fade = CABasicAnimation(keyPath: "opacity")
        fade.fromValue = 0
        fade.toValue = 1
        fade.duration = 0.22
        carrotLayer.add(fade, forKey: "carrot.fade")

        facingRight = x >= rabbitX
        applyFacing()
        state = .waiting
        schedule(after: 0.85) { [weak self] in
            self?.startHops()
        }
    }

    private func startHops() {
        guard active, state == .waiting else { return }
        facingRight = carrotX >= rabbitX
        applyFacing()
        state = .hopping
        hopStep()
    }

    /// 一次只跳一小段，落地停一下再跳下一次
    private func hopStep() {
        guard active, state == .hopping else { return }
        let remaining = carrotX - rabbitX
        let distance = abs(remaining)
        if distance <= 1.5 {
            arrive()
            return
        }

        let direction: CGFloat = remaining > 0 ? 1 : -1
        let step = min(distance, CGFloat.random(in: 26...36))
        let startX = rabbitX
        let endX = startX + direction * step
        let duration = 0.20 + Double(step) * 0.0024
        let height = 4.4 + min(2.4, step * 0.06)
        let steps = 10

        var points: [CGPoint] = []
        var shadowPoints: [CGPoint] = []
        for i in 0...steps {
            let t = CGFloat(i) / CGFloat(steps)
            let x = startX + (endX - startX) * t
            let sy = (surface?(x) ?? dock.maxY) + 0.8
            let arc = CGFloat(sin(Double(t) * Double.pi)) * height
            points.append(CGPoint(x: x, y: sy + arc))
            shadowPoints.append(CGPoint(x: x, y: sy))
        }

        withoutActions {
            rabbitLayer.position = points[points.count - 1]
            shadowLayer.position = shadowPoints[shadowPoints.count - 1]
            shadowLayer.opacity = 0.55
            shadowLayer.transform = CATransform3DIdentity
        }

        let move = CAKeyframeAnimation(keyPath: "position")
        move.values = points.map { NSValue(point: $0) }
        move.duration = duration
        move.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        move.fillMode = .forwards
        move.isRemovedOnCompletion = false
        rabbitLayer.add(move, forKey: "rabbit.hop")

        let shadowMove = CAKeyframeAnimation(keyPath: "position")
        shadowMove.values = shadowPoints.map { NSValue(point: $0) }
        shadowMove.duration = duration
        shadowMove.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        shadowMove.fillMode = .forwards
        shadowMove.isRemovedOnCompletion = false
        shadowLayer.add(shadowMove, forKey: "shadow.move")

        let shadowFade = CAKeyframeAnimation(keyPath: "opacity")
        shadowFade.values = [0.55, 0.25, 0.55]
        shadowFade.keyTimes = [0, 0.5, 1]
        shadowFade.duration = duration
        shadowLayer.add(shadowFade, forKey: "shadow.fade")

        rabbitX = endX
        schedule(after: duration + 0.02) { [weak self] in
            self?.afterStep()
        }
    }

    private func afterStep() {
        guard active, state == .hopping else { return }
        if abs(carrotX - rabbitX) <= 1.5 {
            arrive()
        } else {
            schedule(after: Double.random(in: 0.07...0.14)) { [weak self] in
                self?.hopStep()
            }
        }
    }

    private func arrive() {
        guard active else { return }
        rabbitLayer.removeAnimation(forKey: "rabbit.hop")
        shadowLayer.removeAnimation(forKey: "shadow.move")
        shadowLayer.removeAnimation(forKey: "shadow.fade")
        state = .idle
        withoutActions {
            rabbitLayer.position = CGPoint(x: rabbitX, y: (surface?(rabbitX) ?? dock.maxY) + 0.8)
            shadowLayer.position = CGPoint(x: rabbitX, y: (surface?(rabbitX) ?? dock.maxY) + 0.6)
            shadowLayer.opacity = 0.55
            shadowLayer.transform = CATransform3DIdentity
        }

        let pick = CAKeyframeAnimation(keyPath: "transform.scale")
        pick.values = [1.0, 1.15, 0.1]
        pick.keyTimes = [0, 0.25, 1]
        pick.duration = 0.22
        carrotLayer.add(pick, forKey: "carrot.pick")
        let fade = CABasicAnimation(keyPath: "opacity")
        fade.fromValue = 1
        fade.toValue = 0
        fade.duration = 0.22
        carrotLayer.opacity = 0
        carrotLayer.add(fade, forKey: "carrot.pickFade")

        schedule(after: Double.random(in: 2.4...4.4)) { [weak self] in
            self?.spawnCarrot()
        }
    }

    // MARK: helpers

    private func positionRabbit() {
        let y = (surface?(rabbitX) ?? dock.maxY) + 0.8
        rabbitLayer.position = CGPoint(x: rabbitX, y: y)
        shadowLayer.position = CGPoint(x: rabbitX, y: y - 0.2)
    }

    private func applyFacing() {
        withoutActions {
            rabbitLayer.transform = CATransform3DMakeScale(facingRight ? 1 : -1, 1, 1)
        }
    }

    private func withoutActions(_ body: () -> Void) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        body()
        CATransaction.commit()
    }
}
