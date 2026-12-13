import AppKit

@main
struct BrightnessDragTests {
    @MainActor static func main() {
        _ = NSApplication.shared
        let window = NSWindow(contentRect: NSRect(x: 20, y: 20, width: 280, height: 30),
                              styleMask: .borderless, backing: .buffered, defer: false)
        var commands = [String]()
        let control = DeviceBrightness(deviceID: "test") { args, reply in
            let command = args.last!
            if let line = command.split(separator: "\n").first(where: { $0.contains("put system screen_brightness ") }) {
                commands.append(String(line))
                let raw = line.split(separator: " ")[4]
                reply(true, "raw=\(raw)\nmode=0", nil)
            } else {
                reply(true, "raw=51\nmode=1\nresource=255", nil)
            }
        }
        let toggle = ToggleMenuItemView(title: "Auto Brightness", icon: "sun.max.fill", isOn: true) { _ in }
        let row = BrightnessMenuItemView(control: control, autoSwitch: toggle)
        window.contentView = row
        window.orderFrontRegardless()
        control.refresh()
        row.layoutSubtreeIfNeeded()
        let slider = row.subviews.compactMap { $0 as? NSSlider }.first!
        func event(_ type: NSEvent.EventType, _ x: Double) -> NSEvent {
            NSEvent.mouseEvent(with: type, location: NSPoint(x: x, y: 15), modifierFlags: [],
                               timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber,
                               context: nil, eventNumber: 1, clickCount: 1, pressure: 1)!
        }
        precondition(slider.integerValue == 20 && slider.isEnabled)
        NSApp.finishLaunching()
        for (i, x) in stride(from: 75, through: 200, by: 5).enumerated() {
            let ev = event(i == 0 ? .leftMouseDown : (x == 200 ? .leftMouseUp : .leftMouseDragged), Double(x))
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * 0.003) {
                NSApp.postEvent(ev, atStart: false)
            }
        }
        let end = Date(timeIntervalSinceNow: 0.5)
        while let ev = NSApp.nextEvent(matching: .any, until: end, inMode: .default, dequeue: true) {
            NSApp.sendEvent(ev)
            if Date() > end { break }
        }
        precondition(slider.integerValue > 75 && slider.integerValue == control.percent && control.error == nil)
        precondition((1...3).contains(commands.count))
        print("AppKit drag passed, final value \(slider.integerValue)%, \(commands.count) writes")
    }
}
