import AppKit

setbuf(stdout, nil)

let app = NSApplication.shared

if let idx = CommandLine.arguments.firstIndex(of: "--render-settings") {
    let out = CommandLine.arguments.count > idx + 1
        ? CommandLine.arguments[idx + 1]
        : "snowdock-settings.png"
    let wc = SettingsWindowController()
    guard let view = wc.window?.contentView else { exit(1) }
    view.layoutSubtreeIfNeeded()
    let bounds = view.bounds
    if let rep = view.bitmapImageRepForCachingDisplay(in: bounds) {
        view.cacheDisplay(in: bounds, to: rep)
        if let data = rep.representation(using: .png, properties: [:]) {
            try? data.write(to: URL(fileURLWithPath: out))
        }
    }
    exit(0)
}

if let idx = CommandLine.arguments.firstIndex(of: "--render-preview") {
    let out = CommandLine.arguments.count > idx + 1
        ? CommandLine.arguments[idx + 1]
        : "snowdock-beta-preview.png"
    PreviewRenderer.render(to: out)
    exit(0)
}

let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
