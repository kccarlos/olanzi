import XCTest
import OlanziCore
@testable import OlanziApp

/// 诊断文本用于粘贴到公开 issue：包含版本、权限、连接、电量与日志，设备唯一标识一律掩码。
final class DiagnosticsTests: XCTestCase {
    func testReportIncludesStateAndMasksIdentifiers() {
        var device = DeviceSnapshot()
        device.connected = true
        device.online = true
        device.battery = DeviceBattery(millivolts: 3812, percentage: 64, isCharging: false)
        device.error = "示例错误"
        device.fn = FnStatus(inputPermission: true, accessibilityPermission: false)
        let report = Diagnostics.report(appVersion: "0.1.2", build: "9", system: "macOS 27.2",
                                        bundlePath: "/Applications/Olanzi Open.app", device: device,
                                        logs: ["12:00:01 device-input frame 01 02", "deviceSn=ABCDEF123456 flashId: 0011223344"])
        XCTAssertTrue(report.contains("Olanzi Open 0.1.2 (9)"))
        XCTAssertTrue(report.contains("macOS 27.2"))
        XCTAssertTrue(report.contains("/Applications/Olanzi Open.app"))
        XCTAssertTrue(report.contains("Input Monitoring: granted"))
        XCTAssertTrue(report.contains("Accessibility: missing"))
        XCTAssertTrue(report.contains("Receiver: connected"))
        XCTAssertTrue(report.contains("Device: online"))
        XCTAssertTrue(report.contains("Battery: 64% · 3.812 V"))
        XCTAssertTrue(report.contains("示例错误"))
        XCTAssertTrue(report.contains("device-input frame 01 02"))
        XCTAssertFalse(report.contains("ABCDEF123456"))
        XCTAssertFalse(report.contains("0011223344"))
        XCTAssertTrue(report.contains("deviceSn=<REDACTED>"))
    }

    func testReportWithoutLogsSaysSo() {
        let report = Diagnostics.report(appVersion: "0.1.2", build: "9", system: "macOS", bundlePath: "/x",
                                        device: DeviceSnapshot(), logs: [])
        XCTAssertTrue(report.contains("Receiver: not found"))
        XCTAssertTrue(report.contains("(no recent log entries)"))
    }
}
