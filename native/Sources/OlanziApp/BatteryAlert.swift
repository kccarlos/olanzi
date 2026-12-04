import Foundation
import UserNotifications

/// 低电量提醒：每个阈值只提醒一次；充电或回升到 30% 以上才重置，避免电量在阈值附近抖动时反复打扰。
struct BatteryAlertPolicy {
    static let thresholds = [20, 10]
    static let resetLevel = 30
    private var notifiedFloor: Int?

    mutating func evaluate(percent: Int?, charging: Bool?) -> Int? {
        guard let percent else { return nil }
        if charging == true || percent >= Self.resetLevel {
            notifiedFloor = nil
            return nil
        }
        guard let lowest = Self.thresholds.filter({ percent <= $0 }).min() else { return nil }
        if let floor = notifiedFloor, lowest >= floor { return nil }
        notifiedFloor = lowest
        return lowest
    }
}

/// 首次真正需要提醒时才请求通知权限，不在启动时打扰。
enum LowBatteryNotifier {
    static func post(threshold: Int, title: String, body: String) {
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
            guard granted else { return }
            let content = UNMutableNotificationContent()
            content.title = title
            content.body = body
            content.sound = .default
            center.add(UNNotificationRequest(identifier: "low-battery-\(threshold)", content: content, trigger: nil))
        }
    }
}
