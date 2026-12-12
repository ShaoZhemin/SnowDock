import AppKit

enum DockFitMode {
    case accessibility
    case estimated
    case hidden
    case unsupported
    case occluded
}

struct DockLayout {
    var screenFrame: CGRect
    var dockRect: CGRect
    var iconRects: [CGRect]
}

struct DockSnapshot {
    var layout: DockLayout?
    var mode: DockFitMode
    var message: String
}
