import Foundation

struct SnowConfig: Equatable {
    var amount: Double = 0.78
    var snowfall: Double = 0.70
    var wind: Double = 0.22
    var showIcicles: Bool = true
    var showSnowfall: Bool = true
    var showRabbit: Bool = true
    var visible: Bool = true
    var manualOffset: Double = 0
    var manualWidth: Double = 0
}

final class AppSettings {
    static let shared = AppSettings()

    private let defaults = UserDefaults.standard
    var config: SnowConfig {
        didSet {
            guard config != oldValue else { return }
            save()
            onChange?()
        }
    }
    var onChange: (() -> Void)?

    private init() {
        defaults.register(defaults: [
            "amount": 0.78,
            "snowfall": 0.70,
            "wind": 0.22,
            "showIcicles": true,
            "showSnowfall": true,
            "showRabbit": true,
            "visible": true,
            "manualOffset": 0.0,
            "manualWidth": 0.0,
            "hasLaunched": false
        ])
        config = SnowConfig(
            amount: defaults.double(forKey: "amount"),
            snowfall: defaults.double(forKey: "snowfall"),
            wind: defaults.double(forKey: "wind"),
            showIcicles: defaults.bool(forKey: "showIcicles"),
            showSnowfall: defaults.bool(forKey: "showSnowfall"),
            showRabbit: defaults.bool(forKey: "showRabbit"),
            visible: defaults.bool(forKey: "visible"),
            manualOffset: defaults.double(forKey: "manualOffset"),
            manualWidth: defaults.double(forKey: "manualWidth")
        )
    }

    private func save() {
        defaults.set(config.amount, forKey: "amount")
        defaults.set(config.snowfall, forKey: "snowfall")
        defaults.set(config.wind, forKey: "wind")
        defaults.set(config.showIcicles, forKey: "showIcicles")
        defaults.set(config.showSnowfall, forKey: "showSnowfall")
        defaults.set(config.showRabbit, forKey: "showRabbit")
        defaults.set(config.visible, forKey: "visible")
        defaults.set(config.manualOffset, forKey: "manualOffset")
        defaults.set(config.manualWidth, forKey: "manualWidth")
    }

    var hasLaunched: Bool {
        get { defaults.bool(forKey: "hasLaunched") }
        set { defaults.set(newValue, forKey: "hasLaunched") }
    }
}
