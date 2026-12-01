import AppKit
import WarmthCore

/// The menu bar icon and its menu: a "Warmth" slider, a "Brightness" slider (MacBook
/// screen only, left out when there's none), Turn Off / Turn On, and Quit.
@MainActor
final class MenuBar: NSObject, NSMenuDelegate {
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let slider: NSSlider
    private let valueLabel = NSTextField(labelWithString: "")
    private let onChange: (Double) -> Void
    private let onEnabledChange: (Bool) -> Void
    private let onOpen: () -> Void

    private var enabled: Bool
    private let toggleItem = NSMenuItem(title: "", action: nil, keyEquivalent: "t")

    private let brightness: BrightnessController?
    private let brightnessSlider = ZonedSlider()
    private let brightnessLabel = NSTextField(labelWithString: "")
    private var lastBrightnessSlide = Date.distantPast

    private static let width: CGFloat = 270, inset: CGFloat = 14, icon: CGFloat = 18, gap: CGFloat = 6

    init(warmth: Double, enabled: Bool, brightness: BrightnessController?,
         onChange: @escaping (Double) -> Void, onEnabledChange: @escaping (Bool) -> Void,
         onOpen: @escaping () -> Void) {
        self.onChange = onChange
        self.onEnabledChange = onEnabledChange
        self.onOpen = onOpen
        self.enabled = enabled
        self.brightness = brightness
        slider = NSSlider(value: warmth, minValue: 0, maxValue: 1, target: nil, action: nil)
        super.init()
        slider.target = self
        slider.action = #selector(sliderMoved)
        slider.isContinuous = true
        slider.trackFillColor = .systemOrange

        let menu = NSMenu()
        menu.delegate = self
        let row = NSMenuItem()
        row.view = sliderRow()
        menu.addItem(row)
        if let brightness {
            let brightnessRow = NSMenuItem()
            brightnessRow.view = brightnessRowView()
            menu.addItem(brightnessRow)
            brightnessSlider.onChange = { [weak self] value in
                self?.lastBrightnessSlide = Date()
                // Dragging into the striped zone means you want the dimming: turn back on.
                if BrightnessMapping.isExtraDark(value) { self?.turnOnIfOff() }
                brightness.setSlider(value)
            }
            brightness.onChange = { [weak self] in self?.showBrightness() }
            showBrightness()
        }
        menu.addItem(.separator())
        toggleItem.target = self
        toggleItem.action = #selector(toggleEnabled)
        menu.addItem(toggleItem)
        let quit = NSMenuItem(title: "Quit Warmth", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        quit.target = NSApp
        menu.addItem(quit)
        item.menu = menu
        show(warmth)
    }

    /// The backlight can lag a moment behind a slide; until it settles, don't read it
    /// back as a brightness-key press.
    var brightnessSettled: Bool { Date().timeIntervalSince(lastBrightnessSlide) > 1.5 }

    /// "Warmth ......... 40%" over [sun]——o——[sunset].
    private func sliderRow() -> NSView {
        let view = row(title: "Warmth", value: valueLabel)
        symbol("sun.max", x: Self.inset, in: view)
        symbol("sun.horizon.fill", x: Self.width - Self.inset - Self.icon, in: view)
        slider.frame = sliderFrame
        view.addSubview(slider)
        return view
    }

    /// "Brightness ..... 14%" over [dim sun]▨▨o▨|——[bright sun]; stripes = below Apple's lowest.
    private func brightnessRowView() -> NSView {
        let view = row(title: "Brightness", value: brightnessLabel)
        symbol("sun.min", x: Self.inset, in: view)
        symbol("sun.max", x: Self.width - Self.inset - Self.icon, in: view)
        brightnessSlider.frame = sliderFrame
        view.addSubview(brightnessSlider)
        return view
    }

    private var sliderFrame: NSRect {
        let x = Self.inset + Self.icon + Self.gap
        return NSRect(x: x, y: 6, width: Self.width - 2 * x, height: 22)
    }

    private func row(title: String, value: NSTextField) -> NSView {
        let view = NSView(frame: NSRect(x: 0, y: 0, width: Self.width, height: 60))
        let label = NSTextField(labelWithString: title)
        label.font = .systemFont(ofSize: NSFont.systemFontSize, weight: .semibold)
        label.frame = NSRect(x: Self.inset, y: 34, width: 120, height: 18)
        view.addSubview(label)

        value.font = .monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)
        value.textColor = .secondaryLabelColor
        value.alignment = .right
        value.frame = NSRect(x: Self.width - Self.inset - 80, y: 34, width: 80, height: 18)
        view.addSubview(value)
        return view
    }

    private func symbol(_ name: String, x: CGFloat, in view: NSView) {
        let image = NSImageView(image: NSImage(systemSymbolName: name, accessibilityDescription: nil) ?? NSImage())
        image.contentTintColor = .secondaryLabelColor
        image.frame = NSRect(x: x, y: 8, width: Self.icon, height: Self.icon)
        view.addSubview(image)
    }

    @objc private func sliderMoved() {
        turnOnIfOff() // moving Warmth means you want it on
        show(slider.doubleValue)
        onChange(slider.doubleValue)
    }

    @objc private func toggleEnabled() {
        setEnabled(!enabled)
    }

    private func turnOnIfOff() {
        if !enabled { setEnabled(true) }
    }

    private func setEnabled(_ on: Bool) {
        enabled = on
        show(slider.doubleValue)
        onEnabledChange(on)
    }

    private func show(_ warmth: Double) {
        let percent = Int((warmth * 100).rounded())
        valueLabel.stringValue = percent == 0 ? "Off" : "\(percent)%"
        toggleItem.title = enabled ? "Turn Off" : "Turn On"
        // Setting sun, like the app icon: outline when off, filled when warming.
        let name = !enabled || percent == 0 ? "sun.horizon" : "sun.horizon.fill"
        let image = NSImage(systemSymbolName: name, accessibilityDescription: "Warmth")
        image?.isTemplate = true
        item.button?.image = image
    }

    private func showBrightness() {
        guard let brightness else { return }
        brightnessLabel.stringValue = "\(brightness.percent)%"
        brightnessSlider.value = brightness.sliderPosition
    }

    func menuWillOpen(_ menu: NSMenu) {
        onOpen()
        if brightnessSettled { brightness?.syncWithSystem() }
        showBrightness()
    }
}
