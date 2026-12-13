import AppKit

private final class BrightnessSlider: NSSlider {
    var onRelease: (() -> Void)?
    private(set) var dragging = false

    override func mouseDown(with event: NSEvent) {
        guard isEnabled, let window, let cell = cell as? NSSliderCell else { return }
        // Keep tracking past the edges of the menu, including the last mouse-up.
        let knob = cell.knobRect(flipped: isFlipped)
        let down = convert(event.locationInWindow, from: nil)
        let offset = knob.contains(down) ? down.x - knob.midX : 0
        let track = cell.barRect(flipped: isFlipped)
        let start = track.minX + knob.width / 2
        let span = max(1, track.width - knob.width)
        dragging = true
        var current: NSEvent? = event
        while let next = current, isEnabled {
            let x = convert(next.locationInWindow, from: nil).x - offset
            let percent = min(100, max(0, ((x - start) * 100 / span).rounded()))
            if doubleValue != percent {
                doubleValue = percent
                sendAction(action, to: target)
            }
            if next.type == .leftMouseUp { break }
            current = window.nextEvent(matching: [.leftMouseDragged, .leftMouseUp])
        }
        dragging = false
        onRelease?()
    }
}

final class BrightnessMenuItemView: NSView {
    let control: DeviceBrightness
    private weak var autoSwitch: ToggleMenuItemView?
    private let slider = BrightnessSlider()
    private let value = NSTextField(labelWithString: "")
    private let icon = NSImageView()
    private lazy var valueWidth = value.widthAnchor.constraint(equalToConstant: 48)

    static func makeAutoSwitch(_ control: DeviceBrightness) -> ToggleMenuItemView {
        ToggleMenuItemView(title: L10n.text("Auto Brightness"), icon: "sun.max.fill", isOn: false) {
            [weak control] enabled in control?.setAutomatic(enabled)
        }
    }

    init(control: DeviceBrightness, autoSwitch: ToggleMenuItemView) {
        self.control = control
        self.autoSwitch = autoSwitch
        super.init(frame: NSRect(x: 0, y: 0, width: 280, height: 30))
        slider.minValue = 0
        slider.maxValue = 100
        slider.controlSize = .small
        slider.trackFillColor = .controlAccentColor
        slider.isContinuous = true
        slider.target = self
        slider.action = #selector(changed)
        slider.setAccessibilityLabel(L10n.text("Screen brightness"))
        slider.onRelease = { [weak self] in
            self?.control.finishDragging()
            self?.render()
        }
        value.font = .monospacedDigitSystemFont(ofSize: 12, weight: .regular)
        value.alignment = .right
        for view in [icon, slider, value] as [NSView] {
            addSubview(view)
            view.translatesAutoresizingMaskIntoConstraints = false
            view.centerYAnchor.constraint(equalTo: centerYAnchor).isActive = true
        }
        NSLayoutConstraint.activate([
            icon.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 10),
            icon.widthAnchor.constraint(equalToConstant: 16),
            slider.leadingAnchor.constraint(equalTo: icon.trailingAnchor, constant: 8),
            slider.trailingAnchor.constraint(equalTo: value.leadingAnchor, constant: -8),
            value.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -10),
            valueWidth,
        ])
        NotificationCenter.default.addObserver(
            self, selector: #selector(brightnessChanged(_:)), name: DeviceBrightness.didChange, object: control)
        render()
    }

    required init?(coder: NSCoder) { fatalError() }

    @objc private func changed() {
        control.adjust(to: Int(slider.doubleValue.rounded()))
    }

    @objc private func brightnessChanged(_ notification: Notification) {
        render()
    }

    private func render() {
        autoSwitch?.update(isOn: control.automatic == true, enabled: control.canToggle)
        slider.isEnabled = control.canAdjust
        slider.isHidden = control.percent == nil
        let error = control.error
        value.textColor = error == nil ? .labelColor : .systemRed
        icon.image = NSImage(systemSymbolName: error == nil ? "sun.max" : "exclamationmark.triangle.fill",
                             accessibilityDescription: error)
        icon.contentTintColor = error == nil ? .labelColor : .systemOrange
        valueWidth.constant = control.percent == nil ? 205 : 48
        if let percent = control.percent {
            if !slider.dragging { slider.integerValue = percent }
            value.stringValue = "\(control.estimated ? "~" : "")\(percent)%"
        } else {
            value.stringValue = error == nil ? L10n.text("Reading brightness...") :
                L10n.text(error == "Device disconnected" ? "Device disconnected" : "Brightness unavailable")
        }
        toolTip = L10n.text(error ?? (control.estimated ? "Estimated brightness range" : "Screen brightness"))
        slider.toolTip = toolTip
        value.toolTip = toolTip
        icon.toolTip = toolTip
    }
}
