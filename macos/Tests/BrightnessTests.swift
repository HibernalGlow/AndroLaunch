// Run from the repository root:
// swiftc macos/AndroLaunch/Data/Services/ADB/DeviceBrightness.swift macos/Tests/BrightnessTests.swift -o /tmp/brightness-tests
import Foundation

private final class FakeADB {
    var calls: [[String]] = []
    var completions: [DeviceBrightness.Completion] = []
    var command: String { calls.last!.last! }

    func control(_ id: String) -> DeviceBrightness {
        DeviceBrightness(deviceID: id) { args, completion in
            self.calls.append(args)
            self.completions.append(completion)
        }
    }

    func reply(_ text: String, error: String? = nil) {
        completions.removeFirst()(error == nil, text, error)
    }
}

@main
struct BrightnessTests {
    static func main() {
        var checks = 0
        func check(_ condition: Bool, _ name: String, line: UInt = #line) {
            precondition(condition, "\(name) at line \(line)")
            checks += 1
        }
        for maximum in [255, 4095] {
            let reading = BrightnessReading(output: "raw=40\r\nresource=\(maximum)", cachedMaximum: nil)
            check(reading.percent == (maximum == 255 ? 16 : 1), "low initial brightness")
            check(reading.value(for: -5) == 0 && reading.value(for: 105) == maximum, "clamp")
            check(reading.value(for: 50) == (maximum + 1) / 2, "round half up")
        }
        let adb = FakeADB()
        let a = adb.control("usb")
        let b = adb.control("wifi:1234")
        a.refresh()
        check(!a.canAdjust && a.percent == nil, "no placeholder")
        check(!adb.command.contains("settings put"), "read-only detection")
        adb.reply("raw=128\nmode=1\nresource=255")
        b.refresh()
        adb.reply("raw=41\nmode=0\nmax=4095\nresource=255")
        check(a.percent == 50 && a.automatic == true && b.percent == 1, "separate devices")
        a.adjust(to: 20)
        check(adb.calls.last!.prefix(3) == ["-s", "usb", "shell"], "explicit USB target")
        let off = adb.command.range(of: "settings put system screen_brightness_mode 0")!
        let write = adb.command.range(of: "settings put system screen_brightness 51")!
        check(off.upperBound < write.lowerBound, "disable auto first")
        check(adb.command[write.upperBound...].contains("settings get system screen_brightness"), "verify")
        for index in 0..<1000 { a.adjust(to: index % 100) }
        a.adjust(to: 80)
        a.refresh()
        a.finishDragging()
        check(adb.calls.count == 3 && a.percent == 80 && !a.canToggle, "one in flight")
        adb.reply("raw=51\nmode=0")
        check(a.percent == 80 && adb.command.contains("screen_brightness 204"), "latest on release")
        adb.reply("raw=204\nmode=0")
        check(a.error == nil && a.canToggle && a.percent == 80 && a.automatic == false, "confirmed")
        b.adjust(to: 80)
        check(adb.command.contains("screen_brightness 3276"), "4095 write")
        check(adb.calls.last!.prefix(3) == ["-s", "wifi:1234", "shell"], "explicit wireless target")
        adb.reply("raw=3276\nmode=0")
        b.refresh()
        check(!adb.command.contains("overlay lookup"), "cache device range")
        adb.reply("raw=819\nmode=0")
        check(b.percent == 20 && a.percent == 80, "reload on switch")
        a.setAutomatic(true)
        check(adb.command.contains("put system screen_brightness_mode 1"), "auto switch")
        adb.reply("raw=204\nmode=1")
        a.adjust(to: 52)
        a.finishDragging()
        adb.reply("raw=204\nmode=1", error: "Permission denied")
        check(a.error == "Permission denied" && a.automatic == true && a.percent == 80, "failed mode")
        a.adjust(to: 62)
        adb.reply("raw=153\nmode=0")
        check(a.error != nil && a.percent == 60, "silent rejection shows readback")
        a.adjust(to: 40)
        check(adb.completions.isEmpty, "throttle fast responses")
        a.finishDragging()
        check(adb.command.contains("screen_brightness 102"), "release bypasses timer")
        a.adjust(to: 30)
        a.disconnect()
        adb.reply("raw=102\nmode=0")
        check(!a.canAdjust && a.percent == nil && adb.completions.isEmpty, "disconnect drops pending")
        let c = adb.control("usb")
        c.refresh()
        check(adb.command.contains("overlay lookup"), "new connection probes again")
        adb.reply("raw=null\nmode=1\nmax=null")
        check(c.error != nil && !c.canAdjust && c.canToggle, "read failed, switch still available")
        c.refresh()
        adb.reply("raw=42\nmode=0\nmax=null\npower=1.0")
        c.adjust(to: 100)
        check(c.estimated && adb.command.contains("screen_brightness 255"), "safe fallback")
        adb.reply("", error: "Device offline")
        check(c.error != nil && !c.canAdjust && c.percent == nil, "ADB failure")
        let d = adb.control("tablet")
        d.refresh()
        adb.reply("raw=115\nmode=0\nmax=255")
        d.refresh()
        check(d.canAdjust && d.percent == 45, "cached slider stays enabled during refresh")
        d.adjust(to: 52)
        d.adjust(to: 60)
        d.finishDragging()
        check(d.percent == 60 && adb.completions.count == 1, "drag waits for refresh without blocking UI")
        adb.reply("raw=115\nmode=1")
        check(d.percent == 60 && adb.command.contains("screen_brightness 153"), "late read cannot undo drag")
        adb.reply("raw=153\nmode=0")
        check(d.percent == 60 && d.canAdjust && d.error == nil, "confirmed after refresh")
        print("\(checks) brightness checks passed")
    }
}
