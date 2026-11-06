import AppKit

/// The menu bar icon and its menu: a "Warmth" slider and Quit.
final class MenuBar: NSObject, NSMenuDelegate {
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let slider: NSSlider
    private let valueLabel = NSTextField(labelWithString: "")
    private let onChange: (Double) -> Void
    private let onOpen: () -> Void

    init(warmth: Double, onChange: @escaping (Double) -> Void, onOpen: @escaping () -> Void) {
        self.onChange = onChange
        self.onOpen = onOpen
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
        menu.addItem(.separator())
        let quit = NSMenuItem(title: "Quit Warmth", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        quit.target = NSApp
        menu.addItem(quit)
        item.menu = menu
        show(warmth)
    }

    /// "Warmth ......... 40%" over [sun]——o——[sunset].
    private func sliderRow() -> NSView {
        let width: CGFloat = 270, inset: CGFloat = 14, icon: CGFloat = 18
        let view = NSView(frame: NSRect(x: 0, y: 0, width: width, height: 60))

        let title = NSTextField(labelWithString: "Warmth")
        title.font = .systemFont(ofSize: NSFont.systemFontSize, weight: .semibold)
        title.frame = NSRect(x: inset, y: 34, width: 120, height: 18)
        view.addSubview(title)

        valueLabel.font = .monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)
        valueLabel.textColor = .secondaryLabelColor
        valueLabel.alignment = .right
        valueLabel.frame = NSRect(x: width - inset - 80, y: 34, width: 80, height: 18)
        view.addSubview(valueLabel)

        func symbol(_ name: String, x: CGFloat) {
            let image = NSImageView(image: NSImage(systemSymbolName: name, accessibilityDescription: nil) ?? NSImage())
            image.contentTintColor = .secondaryLabelColor
            image.frame = NSRect(x: x, y: 8, width: icon, height: icon)
            view.addSubview(image)
        }
        symbol("sun.max", x: inset)
        symbol("sun.horizon.fill", x: width - inset - icon)

        let gap: CGFloat = 6
        slider.frame = NSRect(x: inset + icon + gap, y: 6, width: width - 2 * (inset + icon + gap), height: 22)
        view.addSubview(slider)
        return view
    }

    @objc private func sliderMoved() {
        show(slider.doubleValue)
        onChange(slider.doubleValue)
    }

    private func show(_ warmth: Double) {
        let percent = Int((warmth * 100).rounded())
        valueLabel.stringValue = percent == 0 ? "Off" : "\(percent)%"
        // Setting sun, like the app icon: outline when off, filled when warming.
        let name = percent == 0 ? "sun.horizon" : "sun.horizon.fill"
        let image = NSImage(systemSymbolName: name, accessibilityDescription: "Warmth")
        image?.isTemplate = true
        item.button?.image = image
    }

    func menuWillOpen(_ menu: NSMenu) {
        onOpen()
    }
}
