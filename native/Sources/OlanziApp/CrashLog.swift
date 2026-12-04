import Foundation
import MetricKit

/// 上次运行的崩溃摘要；只存一行文本，不存调用栈，进入“复制诊断信息”。
struct CrashSummary {
    let date: Date
    let version: String
    let exceptionType: Int?
    let signal: Int?
    let reason: String?

    var line: String {
        var parts = [ISO8601DateFormatter().string(from: date), version]
        if let exceptionType { parts.append("exception \(exceptionType)") }
        if let signal { parts.append("signal \(signal)") }
        if let reason, !reason.isEmpty { parts.append(reason) }
        return parts.joined(separator: " · ")
    }
}

/// 最近 5 条崩溃摘要，存在 UserDefaults。
final class CrashLog: @unchecked Sendable {
    static let key = "nativeRecentCrashes"
    static let limit = 5
    private let defaults: UserDefaults
    private let lock = NSLock()

    init(defaults: UserDefaults = .standard) { self.defaults = defaults }

    var recent: [String] { lock.withLock { defaults.stringArray(forKey: Self.key) ?? [] } }

    func append(_ lines: [String]) {
        guard !lines.isEmpty else { return }
        lock.withLock {
            let existing = defaults.stringArray(forKey: Self.key) ?? []
            defaults.set(Array((lines.reversed() + existing).prefix(Self.limit)), forKey: Self.key)
        }
    }
}

/// MetricKit 在下次启动后送来上次的崩溃诊断；只取摘要字段。
final class CrashReporter: NSObject, MXMetricManagerSubscriber, @unchecked Sendable {
    let log: CrashLog
    init(log: CrashLog = CrashLog()) {
        self.log = log
        super.init()
        MXMetricManager.shared.add(self)
    }
    deinit { MXMetricManager.shared.remove(self) }

    func didReceive(_ payloads: [MXDiagnosticPayload]) {
        let lines = payloads.flatMap { payload in
            (payload.crashDiagnostics ?? []).map { crash in
                CrashSummary(date: payload.timeStampEnd, version: crash.metaData.applicationBuildVersion,
                             exceptionType: crash.exceptionType?.intValue, signal: crash.signal?.intValue,
                             reason: crash.terminationReason).line
            }
        }
        log.append(lines)
    }
}
