import Foundation

/// 菜单栏图标只表达"现在按设备有没有用"：可用、暂不可用（变暗）、需要处理（角标）。
struct MenuBarStatus: Equatable {
    enum Kind: Equatable { case ready, paused, offline, noReceiver, attention }

    let kind: Kind
    let batteryTitle: String?

    init(demo: Bool, connected: Bool, online: Bool?, pausedForInactivity: Bool,
         needsPermission: Bool, handoffFailed: Bool, batteryPercent: Int?, charging: Bool?) {
        if demo { kind = .ready }
        else if needsPermission || handoffFailed { kind = .attention }
        else if !connected { kind = .noReceiver }
        else if pausedForInactivity { kind = .paused }
        else if online != true { kind = .offline }
        else { kind = .ready }
        // 只在电量低且未充电时占用菜单栏宽度。
        if !demo, kind == .ready, charging != true, let batteryPercent, batteryPercent <= 20 {
            batteryTitle = "\(batteryPercent)%"
        } else {
            batteryTitle = nil
        }
    }

    var dimmed: Bool { [.paused, .offline, .noReceiver].contains(kind) }
    var badge: Bool { kind == .attention }
}
