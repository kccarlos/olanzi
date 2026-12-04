import XCTest
import OlanziCore
@testable import OlanziApp

/// 20% 与 10% 各提醒一次；充电或回升到 30% 以上才重新计数，抖动不会重复打扰。
@MainActor
final class LowBatteryAlertTests: XCTestCase {
    func testPolicyNotifiesOncePerThresholdWithHysteresis() {
        var policy = BatteryAlertPolicy()
        XCTAssertNil(policy.evaluate(percent: 50, charging: false))
        XCTAssertEqual(policy.evaluate(percent: 20, charging: false), 20)
        XCTAssertNil(policy.evaluate(percent: 19, charging: false))
        XCTAssertNil(policy.evaluate(percent: 21, charging: false))
        XCTAssertNil(policy.evaluate(percent: 20, charging: false))
        XCTAssertEqual(policy.evaluate(percent: 9, charging: false), 10)
        XCTAssertNil(policy.evaluate(percent: 5, charging: false))
        XCTAssertNil(policy.evaluate(percent: 5, charging: true))
        XCTAssertEqual(policy.evaluate(percent: 5, charging: false), 10)
        XCTAssertNil(policy.evaluate(percent: 35, charging: false))
        XCTAssertEqual(policy.evaluate(percent: 15, charging: false), 20)
        XCTAssertNil(policy.evaluate(percent: nil, charging: false))
    }

    func testPolicyJumpingStraightBelowTenNotifiesOnlyLowest() {
        var policy = BatteryAlertPolicy()
        XCTAssertEqual(policy.evaluate(percent: 8, charging: nil), 10)
        XCTAssertNil(policy.evaluate(percent: 8, charging: nil))
    }

    func testModelNotifiesFromSnapshotsAndRespectsSwitch() throws {
        let suite = "olanzi-battery-tests-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        var posted: [Int] = []
        let model = AppModel(demo: false, defaults: defaults, readPermissions: { FnStatus() },
                             notifyLowBattery: { posted.append($0) })
        XCTAssertTrue(model.lowBatteryAlerts)
        model.receive(battery(18))
        model.receive(battery(17))
        XCTAssertEqual(posted, [20])
        model.lowBatteryAlerts = false
        model.receive(battery(9))
        XCTAssertEqual(posted, [20])
        XCTAssertEqual(defaults.object(forKey: "nativeLowBatteryAlerts") as? Bool, false)
    }

    func testOfflineDeviceDoesNotNotify() throws {
        let suite = "olanzi-battery-offline-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        var posted: [Int] = []
        let model = AppModel(demo: false, defaults: defaults, readPermissions: { FnStatus() },
                             notifyLowBattery: { posted.append($0) })
        var value = battery(5)
        value.online = false
        model.receive(value)
        XCTAssertEqual(posted, [])
    }

    private func battery(_ percent: Int) -> DeviceSnapshot {
        var value = DeviceSnapshot()
        value.connected = true
        value.online = true
        value.battery = DeviceBattery(millivolts: 3600, percentage: percent, isCharging: false)
        return value
    }
}
