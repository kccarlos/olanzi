import AppKit
import OSLog
import OlanziCore

/// “复制诊断信息”：给 issue 用的纯文本。只含版本、权限、连接与最近日志；设备唯一标识一律掩码。
enum Diagnostics {
    static let subsystem = "com.github.kccarlos.olanzi-open"

    static func report(appVersion: String, build: String, system: String, bundlePath: String,
                       device: DeviceSnapshot, logs: [String], crashes: [String] = []) -> String {
        func permission(_ value: Bool?) -> String { value == true ? "granted" : value == false ? "missing" : "unknown" }
        var lines = [
            "Olanzi Open \(appVersion) (\(build)) · \(system)",
            "App: \(bundlePath)",
            "Input Monitoring: \(permission(device.fn.inputPermission))",
            "Accessibility: \(permission(device.fn.accessibilityPermission))",
            "Receiver: \(device.connected ? "connected" : "not found")",
            "Device: \(device.online == true ? "online" : device.online == false ? "offline" : "unknown")",
            "Heartbeat: \(device.heartbeatPausedForInactivity ? "paused (idle)" : device.heartbeatEnabled ? "running" : "stopped")",
        ]
        if let battery = device.battery {
            var text = "Battery: "
            if let percent = battery.percentage { text += "\(percent)% · " }
            text += String(format: "%.3f V", Double(battery.millivolts) / 1000)
            if battery.isCharging == true { text += " · charging" }
            lines.append(text)
        }
        for (label, value) in [("Device error", device.error), ("Battery error", device.batteryError),
                               ("Input error", device.fn.error), ("Usage error", device.usageError)] {
            if let value { lines.append("\(label): \(value)") }
        }
        lines.append("")
        lines.append(crashes.isEmpty ? "Recent crashes: none reported" : "Recent crashes:\n" + crashes.joined(separator: "\n"))
        lines.append("")
        lines.append("Recent log (last 10 minutes):")
        lines.append(contentsOf: logs.isEmpty ? ["(no recent log entries)"] : logs)
        return mask(lines.joined(separator: "\n"))
    }

    /// 防御性掩码：即使日志里出现 deviceSn / flashId 字段，也不把完整值贴到公开 issue。
    static func mask(_ text: String) -> String {
        text.replacingOccurrences(of: #"(deviceSn|flashId)(\s*[:=]\s*)\S+"#, with: "$1$2<REDACTED>",
                                  options: .regularExpression)
    }

    /// 只读本进程、本子系统最近的日志；读取失败时返回空，不影响复制其余信息。
    static func recentLogLines(minutes: Double = 10, limit: Int = 200) -> [String] {
        guard let store = try? OSLogStore(scope: .currentProcessIdentifier) else { return [] }
        let position = store.position(date: Date().addingTimeInterval(-minutes * 60))
        let predicate = NSPredicate(format: "subsystem == %@", subsystem)
        guard let entries = try? store.getEntries(at: position, matching: predicate) else { return [] }
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss.SSS"
        let lines = entries.compactMap { $0 as? OSLogEntryLog }.map {
            "\(formatter.string(from: $0.date)) [\($0.category)] \($0.composedMessage)"
        }
        return Array(lines.suffix(limit))
    }

    @MainActor static func copy(device: DeviceSnapshot) {
        let text = report(appVersion: AppLinks.appVersion, build: AppLinks.appBuild,
                          system: "macOS " + ProcessInfo.processInfo.operatingSystemVersionString,
                          bundlePath: Bundle.main.bundlePath, device: device, logs: recentLogLines(),
                          crashes: CrashLog().recent)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }
}
