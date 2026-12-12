import AppKit

final class SettingsWindowController: NSWindowController {
    private let settings = AppSettings.shared
    private let statusDot = NSView()
    private let statusLabel = NSTextField(labelWithString: "正在检测 Dock…")
    private let permissionButton = NSButton(title: "去授权…", target: nil, action: nil)
    private let amountSlider = NSSlider()
    private let snowfallSlider = NSSlider()
    private let windSlider = NSSlider()
    private let amountValue = NSTextField(labelWithString: "")
    private let snowfallValue = NSTextField(labelWithString: "")
    private let windValue = NSTextField(labelWithString: "")
    private let offsetSlider = NSSlider()
    private let widthSlider = NSSlider()
    private let offsetValue = NSTextField(labelWithString: "")
    private let widthValue = NSTextField(labelWithString: "")
    private let icicleCheck = NSButton(checkboxWithTitle: "显示冰锥", target: nil, action: nil)
    private let snowfallCheck = NSButton(checkboxWithTitle: "显示飘雪", target: nil, action: nil)
    private let rabbitCheck = NSButton(checkboxWithTitle: "小兔子", target: nil, action: nil)

    var onRescan: (() -> Void)?
    var onPermission: (() -> Void)?

    init() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 430, height: 572),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = "SnowDock 设置"
        window.isReleasedWhenClosed = false
        window.center()
        window.backgroundColor = .windowBackgroundColor
        super.init(window: window)
        buildUI()
        refreshControls()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private func buildUI() {
        guard let window, let content = window.contentView else { return }

        let stack = NSStackView()
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 16
        stack.translatesAutoresizingMaskIntoConstraints = false
        content.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 26),
            stack.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -26),
            stack.topAnchor.constraint(equalTo: content.topAnchor, constant: 24)
        ])
        let width = stack.widthAnchor

        // header
        let icon = NSImageView()
        icon.image = NSImage(systemSymbolName: "snowflake", accessibilityDescription: nil)
        icon.symbolConfiguration = .init(pointSize: 30, weight: .light)
        icon.contentTintColor = .labelColor
        icon.translatesAutoresizingMaskIntoConstraints = false
        icon.widthAnchor.constraint(equalToConstant: 38).isActive = true
        icon.heightAnchor.constraint(equalToConstant: 38).isActive = true

        let title = NSTextField(labelWithString: "SnowDock")
        title.font = .systemFont(ofSize: 20, weight: .semibold)
        let subtitle = NSTextField(labelWithString: "给 Dock 的顶沿，下一点安静的雪")
        subtitle.font = .systemFont(ofSize: 11.5)
        subtitle.textColor = .secondaryLabelColor

        let titleStack = NSStackView(views: [title, subtitle])
        titleStack.orientation = .vertical
        titleStack.alignment = .leading
        titleStack.spacing = 3

        let header = NSStackView(views: [icon, titleStack])
        header.orientation = .horizontal
        header.alignment = .centerY
        header.spacing = 12
        stack.addArrangedSubview(header)
        header.widthAnchor.constraint(equalTo: width).isActive = true

        // status card
        let card = NSView()
        card.wantsLayer = true
        card.layer?.cornerRadius = 10
        card.layer?.backgroundColor = NSColor.quaternaryLabelColor.withAlphaComponent(0.16).cgColor
        card.translatesAutoresizingMaskIntoConstraints = false

        statusDot.wantsLayer = true
        statusDot.layer?.cornerRadius = 4
        statusDot.layer?.backgroundColor = NSColor.systemOrange.cgColor
        statusDot.translatesAutoresizingMaskIntoConstraints = false
        statusDot.widthAnchor.constraint(equalToConstant: 8).isActive = true
        statusDot.heightAnchor.constraint(equalToConstant: 8).isActive = true

        statusLabel.font = .systemFont(ofSize: 11.5)
        statusLabel.textColor = .secondaryLabelColor
        statusLabel.lineBreakMode = .byTruncatingTail

        permissionButton.target = self
        permissionButton.action = #selector(permissionPressed)
        permissionButton.bezelStyle = .rounded
        permissionButton.controlSize = .small

        let statusRow = NSStackView(views: [statusDot, statusLabel, NSView(), permissionButton])
        statusRow.orientation = .horizontal
        statusRow.alignment = .centerY
        statusRow.spacing = 8
        statusRow.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(statusRow)
        NSLayoutConstraint.activate([
            statusRow.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 12),
            statusRow.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -10),
            statusRow.topAnchor.constraint(equalTo: card.topAnchor, constant: 9),
            statusRow.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -9)
        ])
        stack.addArrangedSubview(card)
        card.widthAnchor.constraint(equalTo: width).isActive = true

        // sliders
        addSliderRow(to: stack, width: width,
                     title: "积雪厚度", valueLabel: amountValue,
                     slider: amountSlider, min: 0.35, max: 1.40, action: #selector(amountChanged))
        addSliderRow(to: stack, width: width,
                     title: "飘雪密度", valueLabel: snowfallValue,
                     slider: snowfallSlider, min: 0.0, max: 1.0, action: #selector(snowfallChanged))
        addSliderRow(to: stack, width: width,
                     title: "风力", valueLabel: windValue,
                     slider: windSlider, min: -1.0, max: 1.0, action: #selector(windChanged))

        let calTitle = NSTextField(labelWithString: "手动校准（未授权时可用）")
        calTitle.font = .systemFont(ofSize: 11, weight: .semibold)
        calTitle.textColor = .secondaryLabelColor
        stack.addArrangedSubview(calTitle)

        let note = NSTextField(wrappingLabelWithString: "授权辅助功能后，雪带会自动贴合 Dock，下面的数值不再生效。")
        note.font = .systemFont(ofSize: 10.5)
        note.textColor = .tertiaryLabelColor
        stack.addArrangedSubview(note)
        note.widthAnchor.constraint(equalTo: width).isActive = true

        addSliderRow(to: stack, width: width,
                     title: "水平偏移", valueLabel: offsetValue,
                     slider: offsetSlider, min: -400, max: 400, action: #selector(offsetChanged))
        addSliderRow(to: stack, width: width,
                     title: "雪带宽度", valueLabel: widthValue,
                     slider: widthSlider, min: 0, max: 1700, action: #selector(widthChanged))

        icicleCheck.target = self
        icicleCheck.action = #selector(iciclesChanged)
        snowfallCheck.target = self
        snowfallCheck.action = #selector(snowfallToggled)
        rabbitCheck.target = self
        rabbitCheck.action = #selector(rabbitToggled)
        let checkRow = NSStackView(views: [icicleCheck, snowfallCheck, rabbitCheck, NSView()])
        checkRow.orientation = .horizontal
        checkRow.spacing = 18
        stack.addArrangedSubview(checkRow)
        checkRow.widthAnchor.constraint(equalTo: width).isActive = true

        // buttons
        let rescan = NSButton(title: "重新检测 Dock", target: self, action: #selector(rescanPressed))
        rescan.bezelStyle = .rounded
        let done = NSButton(title: "完成", target: self, action: #selector(donePressed))
        done.bezelStyle = .rounded
        done.keyEquivalent = "\r"
        let buttonRow = NSStackView(views: [rescan, NSView(), done])
        buttonRow.orientation = .horizontal
        buttonRow.alignment = .centerY
        buttonRow.spacing = 10
        stack.addArrangedSubview(buttonRow)
        buttonRow.widthAnchor.constraint(equalTo: width).isActive = true

        let footer = NSTextField(labelWithString: "v0.2.1 β · 菜单栏常驻 · Dock 顶部积雪")
        footer.font = .systemFont(ofSize: 10)
        footer.textColor = .tertiaryLabelColor
        stack.addArrangedSubview(footer)

        window.initialFirstResponder = amountSlider
    }

    private func addSliderRow(to stack: NSStackView, width: NSLayoutDimension,
                              title: String, valueLabel: NSTextField,
                              slider: NSSlider, min: Double, max: Double,
                              action: Selector) {
        let name = NSTextField(labelWithString: title)
        name.font = .systemFont(ofSize: 12, weight: .medium)
        valueLabel.font = .monospacedDigitSystemFont(ofSize: 11, weight: .regular)
        valueLabel.textColor = .secondaryLabelColor
        valueLabel.alignment = .right

        let header = NSStackView(views: [name, NSView(), valueLabel])
        header.orientation = .horizontal
        header.alignment = .centerY
        header.spacing = 6

        slider.minValue = min
        slider.maxValue = max
        slider.target = self
        slider.action = action
        slider.isContinuous = true
        slider.controlSize = .small

        let row = NSStackView(views: [header, slider])
        row.orientation = .vertical
        row.alignment = .leading
        row.spacing = 5
        header.widthAnchor.constraint(equalTo: row.widthAnchor).isActive = true
        slider.widthAnchor.constraint(equalTo: row.widthAnchor).isActive = true
        stack.addArrangedSubview(row)
        row.widthAnchor.constraint(equalTo: width).isActive = true
    }

    func updateStatus(_ snapshot: DockSnapshot) {
        let color: NSColor
        switch snapshot.mode {
        case .accessibility: color = .systemGreen
        case .estimated: color = .systemOrange
        case .hidden: color = .systemGray
        case .unsupported: color = .systemRed
        case .occluded: color = .systemBlue
        }
        statusDot.layer?.backgroundColor = color.cgColor
        statusLabel.stringValue = snapshot.message
        permissionButton.isHidden = AXIsProcessTrusted()
    }

    private func refreshControls() {
        let c = settings.config
        amountSlider.doubleValue = c.amount
        snowfallSlider.doubleValue = c.snowfall
        windSlider.doubleValue = c.wind
        icicleCheck.state = c.showIcicles ? .on : .off
        snowfallCheck.state = c.showSnowfall ? .on : .off
        rabbitCheck.state = c.showRabbit ? .on : .off
        offsetSlider.doubleValue = c.manualOffset
        widthSlider.doubleValue = c.manualWidth
        offsetValue.stringValue = String(format: "%+.0f px", c.manualOffset)
        widthValue.stringValue = c.manualWidth > 200 ? String(format: "%.0f px", c.manualWidth) : "自动"
        amountValue.stringValue = String(format: "%.2f", c.amount)
        snowfallValue.stringValue = "\(Int(c.snowfall * 100))%"
        windValue.stringValue = String(format: "%+.1f", c.wind)
        permissionButton.isHidden = AXIsProcessTrusted()
    }

    @objc private func amountChanged() {
        var c = settings.config
        c.amount = amountSlider.doubleValue
        settings.config = c
        amountValue.stringValue = String(format: "%.2f", c.amount)
    }

    @objc private func snowfallChanged() {
        var c = settings.config
        c.snowfall = snowfallSlider.doubleValue
        settings.config = c
        snowfallValue.stringValue = "\(Int(c.snowfall * 100))%"
    }

    @objc private func windChanged() {
        var c = settings.config
        c.wind = windSlider.doubleValue
        settings.config = c
        windValue.stringValue = String(format: "%+.1f", c.wind)
    }

    @objc private func offsetChanged() {
        var c = settings.config
        c.manualOffset = offsetSlider.doubleValue
        settings.config = c
        offsetValue.stringValue = String(format: "%+.0f px", c.manualOffset)
    }

    @objc private func widthChanged() {
        var c = settings.config
        c.manualWidth = widthSlider.doubleValue
        settings.config = c
        widthValue.stringValue = c.manualWidth > 200 ? String(format: "%.0f px", c.manualWidth) : "自动"
    }

    @objc private func iciclesChanged() {
        var c = settings.config
        c.showIcicles = icicleCheck.state == .on
        settings.config = c
    }

    @objc private func snowfallToggled() {
        var c = settings.config
        c.showSnowfall = snowfallCheck.state == .on
        settings.config = c
    }

    @objc private func rabbitToggled() {
        var c = settings.config
        c.showRabbit = rabbitCheck.state == .on
        settings.config = c
    }

    @objc private func rescanPressed() { onRescan?() }
    @objc private func permissionPressed() { onPermission?() }
    @objc private func donePressed() { window?.close() }
}
