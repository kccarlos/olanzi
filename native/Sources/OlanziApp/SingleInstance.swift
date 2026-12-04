import AppKit

/// 同一 bundle id 只运行一份：brew 安装版与本地构建同时运行会争抢设备接口与输入权限（症状如 0xE00002C5）。
/// 后启动的一份把前台交给已在运行的那份，然后直接退出。演示模式不碰设备，不受限制。
enum SingleInstance {
    static func handoffTarget(selfPID: Int32, running: [(pid: Int32, url: URL?)], demo: Bool) -> URL? {
        guard !demo else { return nil }
        return running.first { $0.pid != selfPID }.map { $0.url ?? URL(fileURLWithPath: "/Applications/Olanzi Open.app") }
    }

    /// 发现已有实例时，把焦点让给它并让它显示主窗口（发送 reopen），返回 true 表示本进程应立即退出。
    /// macOS 14 起是协作式激活：后启动的这份必须先 yieldActivation，对方的 NSApp.activate() 才能接住焦点。
    @MainActor static func yieldIfAlreadyRunning(demo: Bool) -> Bool {
        guard let bundleID = Bundle.main.bundleIdentifier else { return false }
        let apps = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID)
        let selfPID = ProcessInfo.processInfo.processIdentifier
        guard let target = handoffTarget(selfPID: selfPID, running: apps.map { (pid: $0.processIdentifier, url: $0.bundleURL) },
                                         demo: demo),
              let other = apps.first(where: { $0.processIdentifier != selfPID }) else { return false }
        NSApp.yieldActivation(to: other)
        other.activate(from: .current, options: [])
        NSWorkspace.shared.openApplication(at: target, configuration: NSWorkspace.OpenConfiguration())
        // 给 window server 一点时间完成焦点交接，再由调用方退出。
        RunLoop.current.run(until: Date().addingTimeInterval(0.3))
        return true
    }
}
