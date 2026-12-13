import Foundation
import OSLog

/// The settings scale may differ from the panel's hardware backlight scale.
struct BrightnessReading {
    let raw: Int?
    let automatic: Bool?
    let maximum: Int?
    let limit: Int

    init(output: String, cachedMaximum: Int?, fallback: Int = 255) {
        var values: [String: Int] = [:]
        for line in output.split(whereSeparator: \.isNewline) {
            let parts = line.split(separator: "=", maxSplits: 1)
            guard parts.count == 2, let number = Int(parts[1]), number >= 0 else { continue }
            values[String(parts[0])] = number
        }
        automatic = values["mode"].flatMap { $0 <= 1 ? $0 == 1 : nil }
        let current = values["raw"].flatMap { $0 <= 65535 ? $0 : nil }
        raw = current
        maximum = [cachedMaximum, values["max"], values["resource"], values["power"]]
            .compactMap { $0 }
            .first { (2...65535).contains($0) && $0 >= (current ?? 0) }
        // Never probe by writing 260. Keep the largest observed safe value
        // across writes so lowering the brightness doesn't change the scale.
        limit = maximum ?? max(fallback, current ?? 0)
    }

    var percent: Int? { raw.map { Int((Double($0) * 100 / Double(limit)).rounded()) } }

    func value(for percent: Int) -> Int {
        Int((Double(min(100, max(0, percent))) * Double(limit) / 100).rounded())
    }
}

/// Owned by one device menu for the lifetime of its connection. All state
/// transitions, including executeADBCommand completions, run on the main queue.
final class DeviceBrightness: NSObject {
    typealias Completion = (Bool, String?, String?) -> Void
    typealias Execute = ([String], @escaping Completion) -> Void

    private enum Request: Equatable {
        case read
        case automatic(Bool)
        case manual(Int)
    }

    private let deviceID: String
    private let execute: Execute
    private var active: Request?
    private var pending: Int?
    private var throttle: DispatchWorkItem?
    private var released = false
    private var connected = true
    private var reading = BrightnessReading(output: "", cachedMaximum: nil)
    private(set) var error: String?
    static let didChange = Notification.Name("com.senpai.AndroLaunch.BrightnessChanged")
    private let log = Logger(subsystem: "com.senpai.AndroLaunch", category: "Brightness")

    private func notifyViews() {
        NotificationCenter.default.post(name: Self.didChange, object: self)
    }

    init(deviceID: String, execute: @escaping Execute) {
        self.deviceID = deviceID
        self.execute = execute
    }

    var percent: Int? {
        if let pending { return pending }
        if case .manual(let percent) = active { return percent }
        return reading.percent
    }

    var automatic: Bool? {
        if case .automatic(let enabled) = active { return enabled }
        if case .manual = active { return false }
        return reading.automatic
    }

    var canToggle: Bool { connected && automatic != nil && active == nil && pending == nil }
    var canAdjust: Bool {
        if case .automatic = active { return false }
        // A refresh can run behind an existing reading. Queue the drag until
        // that read finishes so it uses the latest range and mode.
        return connected && percent != nil
    }
    var estimated: Bool { reading.maximum == nil && reading.raw != nil }

    func refresh() {
        guard connected, active == nil, pending == nil else { return }
        start(.read)
    }

    func setAutomatic(_ enabled: Bool) {
        guard canToggle else { return }
        start(.automatic(enabled))
    }

    func adjust(to percent: Int) {
        guard canAdjust else { return }
        let value = min(100, max(0, percent))
        released = false
        pending = active == .manual(value) ? nil : value
        error = nil
        pump()
        notifyViews()
    }

    func finishDragging() {
        released = true
        throttle?.cancel()
        throttle = nil
        pump()
    }

    func disconnect() {
        connected = false
        throttle?.cancel()
        throttle = nil
        pending = nil
        active = nil
        reading = BrightnessReading(output: "", cachedMaximum: nil)
        error = "Device disconnected"
        notifyViews()
    }

    private func pump() {
        guard connected, active == nil, throttle == nil, let pending else { return }
        self.pending = nil
        if released {
            start(.manual(pending))
            return
        }
        let cooldown = DispatchWorkItem { [weak self] in
            self?.throttle = nil
            self?.pump()
        }
        throttle = cooldown
        DispatchQueue.main.asyncAfter(deadline: .now() + .milliseconds(100), execute: cooldown)
        start(.manual(pending))
    }

    private static let read = """
        echo "raw=$(settings get system screen_brightness)"
        echo "mode=$(settings get system screen_brightness_mode)"
        """

    // Filter dumpsys on the device. Float limits and sysfs backlight values
    // are not in the units used by settings put system screen_brightness.
    private static let detect = """
        echo "max=$(settings get system screen_brightness_max 2>/dev/null)"
        echo "resource=$(cmd overlay lookup android android:integer/config_screenBrightnessSettingMaximum 2>/dev/null)"
        echo "power=$(dumpsys power 2>/dev/null | sed -n 's/^[[:space:]]*mScreenBrightnessSettingMaximum=\\([0-9][0-9]*\\)$/\\1/p' | head -n 1)"
        """

    private func start(_ request: Request) {
        active = request
        error = nil
        notifyViews()
        let command: String
        switch request {
        case .read:
            command = Self.read + (reading.maximum == nil ? "\n" + Self.detect : "")
        case .automatic(let enabled):
            command = """
                settings put system screen_brightness_mode \(enabled ? 1 : 0) || failed=1
                \(Self.read)
                exit ${failed:-0}
                """
        case .manual(let percent):
            command = """
                if [ "$(settings get system screen_brightness_mode)" = 0 ] ||
                   { settings put system screen_brightness_mode 0 && [ "$(settings get system screen_brightness_mode)" = 0 ]; }; then
                    settings put system screen_brightness \(reading.value(for: percent)) || failed=1
                else
                    failed=1
                fi
                \(Self.read)
                exit ${failed:-0}
                """
        }
        execute(["-s", deviceID, "shell", command]) { [weak self] success, output, detail in
            guard let self, self.connected else { return }
            self.complete(request, success: success, output: output ?? "", detail: detail)
        }
    }

    private func complete(_ request: Request, success: Bool, output: String, detail: String?) {
        let result = BrightnessReading(output: output, cachedMaximum: reading.maximum, fallback: reading.limit)
        var matches = success
        switch request {
        case .read: break
        case .automatic(let enabled): matches = matches && result.automatic == enabled
        case .manual(let percent):
            matches = matches && result.automatic == false && result.raw == reading.value(for: percent)
        }
        active = nil
        reading = result
        if !matches {
            let message = detail?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            error = message.isEmpty ? (request == .read ? "Brightness unavailable" : "Brightness change failed") : message
        } else if result.raw == nil {
            error = "Brightness unavailable"
        }
        if result.raw == nil { pending = nil }
        if error != nil {
            log.error("Brightness request failed or readback did not match")
        } else if request == .read || pending == nil {
            log.notice("Brightness \(request == .read ? "read" : "confirmed", privacy: .public) \(result.percent ?? -1)%")
        }
        pump()
        notifyViews()
    }
}
