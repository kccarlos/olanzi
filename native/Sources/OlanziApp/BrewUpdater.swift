import AppKit
import SwiftUI
import OSLog

/// 一键更新：Homebrew 安装的副本由 App 代为运行 `brew upgrade`，保持 brew 记录的版本与实际一致。
/// 流程：启动脱离的 shell 脚本 → App 退出 → 脚本等 App 进程结束后刷新 tap 并升级 → 无论成败都重新打开 App。
enum BrewUpdater {
    static let cask = "kccarlos/tap/olanzi-open"
    private static let log = Logger(subsystem: "com.github.kccarlos.olanzi-open", category: "update")

    /// 只有装在 /Applications 且 Caskroom 里有本 cask 时才认为是 brew 安装；返回 brew 可执行文件路径。
    static func locate(bundlePath: String = Bundle.main.bundlePath,
                       fileExists: (String) -> Bool = { FileManager.default.fileExists(atPath: $0) }) -> String? {
        guard bundlePath == "/Applications/Olanzi Open.app" else { return nil }
        for prefix in ["/opt/homebrew", "/usr/local"] where fileExists("\(prefix)/bin/brew")
            && fileExists("\(prefix)/Caskroom/olanzi-open") {
            return "\(prefix)/bin/brew"
        }
        return nil
    }

    static func script(brew: String, log: String, bundleID: String, parentPID: Int32) -> String {
        func quote(_ text: String) -> String { "'" + text.replacingOccurrences(of: "'", with: "'\\''") + "'" }
        return """
            export PATH=\(quote((brew as NSString).deletingLastPathComponent)):/usr/bin:/bin:/usr/sbin:/sbin
            while kill -0 \(parentPID) 2>/dev/null; do sleep 0.2; done
            {
              echo "== $(date) =="
              tap="$(\(quote(brew)) --repository kccarlos/tap)"
              git -C "$tap" pull --ff-only -q
              HOMEBREW_NO_AUTO_UPDATE=1 \(quote(brew)) upgrade --cask \(cask)
            } >> \(quote(log)) 2>&1
            open -b \(bundleID)

            """
    }

    static var logPath: String {
        (NSHomeDirectory() as NSString).appendingPathComponent("Library/Logs/Olanzi Open/update.log")
    }

    /// 启动更新脚本后退出 App；脚本在 App 退出后继续运行（NSTask 子进程不随父进程结束）。
    @MainActor static func installAndRelaunch(brew: String) {
        try? FileManager.default.createDirectory(atPath: (logPath as NSString).deletingLastPathComponent,
                                                 withIntermediateDirectories: true)
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/sh")
        process.arguments = ["-c", script(brew: brew, log: logPath,
                                          bundleID: Bundle.main.bundleIdentifier ?? "com.github.kccarlos.olanzi-open",
                                          parentPID: ProcessInfo.processInfo.processIdentifier)]
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        do {
            try process.run()
        } catch {
            log.error("update launch failed: \(error.localizedDescription, privacy: .public)")
            return
        }
        NSApp.terminate(nil)
    }
}

/// 新版本提示：brew 安装的副本给“立即更新”按钮，其余给下载链接；两者都可查看发布说明。
struct UpdateNotice: View {
    @ObservedObject var model: AppModel
    let update: AppUpdate
    private let brew = BrewUpdater.locate()

    var body: some View {
        HStack(spacing: 8) {
            Label(model.lf("新版本 %@ 可用", update.version), systemImage: "arrow.down.circle")
                .foregroundStyle(Palette.accent)
            if let brew {
                Button(model.l("立即更新")) { BrewUpdater.installAndRelaunch(brew: brew) }
                    .help(model.l("退出 App，用 Homebrew 升级，完成后自动重新打开。"))
            } else {
                Link(model.l("下载"), destination: update.url)
            }
            Link(model.l("更新内容"), destination: update.url).foregroundStyle(.secondary)
        }
    }
}
