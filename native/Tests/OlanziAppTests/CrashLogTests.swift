import XCTest
import OlanziCore
@testable import OlanziApp

/// MetricKit 上报的崩溃只保留一行摘要（时间、版本、异常/信号、原因），最多 5 条，进入诊断信息。
final class CrashLogTests: XCTestCase {
    func testSummaryLine() {
        let summary = CrashSummary(date: Date(timeIntervalSince1970: 0), version: "0.1.2", exceptionType: 1,
                                   signal: 11, reason: "Namespace SIGNAL, Code 11")
        XCTAssertEqual(summary.line, "1970-01-01T00:00:00Z · 0.1.2 · exception 1 · signal 11 · Namespace SIGNAL, Code 11")
        XCTAssertEqual(CrashSummary(date: Date(timeIntervalSince1970: 0), version: "0.1.2", exceptionType: nil,
                                    signal: nil, reason: nil).line, "1970-01-01T00:00:00Z · 0.1.2")
    }

    func testStoreKeepsNewestFive() throws {
        let suite = "olanzi-crash-tests-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = CrashLog(defaults: defaults)
        for index in 0..<7 { store.append(["crash \(index)"]) }
        XCTAssertEqual(store.recent, ["crash 6", "crash 5", "crash 4", "crash 3", "crash 2"])
    }

    func testDiagnosticsListsCrashes() {
        let report = Diagnostics.report(appVersion: "0.1.3", build: "1", system: "macOS", bundlePath: "/x",
                                        device: DeviceSnapshot(), logs: [], crashes: ["1970-01-01T00:00:00Z · 0.1.2 · signal 11"])
        XCTAssertTrue(report.contains("Recent crashes:\n1970-01-01T00:00:00Z · 0.1.2 · signal 11"))
        let none = Diagnostics.report(appVersion: "0.1.3", build: "1", system: "macOS", bundlePath: "/x",
                                      device: DeviceSnapshot(), logs: [])
        XCTAssertTrue(none.contains("Recent crashes: none reported"))
    }
}
