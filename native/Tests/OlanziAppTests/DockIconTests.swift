import XCTest
import AppKit
import OlanziCore
@testable import OlanziApp

/// Dock 图标设置：默认保持原行为（窗口打开时显示），关闭后窗口打开也只留菜单栏图标。
@MainActor
final class DockIconTests: XCTestCase {
    func testPolicyShowsDockIconOnlyWhenEnabledAndWindowVisible() {
        XCTAssertEqual(DockIconPolicy.activationPolicy(showsDockIcon: true, windowVisible: true), .regular)
        XCTAssertEqual(DockIconPolicy.activationPolicy(showsDockIcon: true, windowVisible: false), .accessory)
        XCTAssertEqual(DockIconPolicy.activationPolicy(showsDockIcon: false, windowVisible: true), .accessory)
        XCTAssertEqual(DockIconPolicy.activationPolicy(showsDockIcon: false, windowVisible: false), .accessory)
    }

    func testPreferenceDefaultsOnPersistsAndNotifies() throws {
        let suite = "olanzi-dock-tests-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let model = AppModel(demo: false, defaults: defaults, readPermissions: { FnStatus() })
        XCTAssertTrue(model.showsDockIcon)
        var changes = 0
        model.didChange = { changes += 1 }
        model.showsDockIcon = false
        XCTAssertEqual(changes, 1)
        XCTAssertFalse(AppModel(demo: false, defaults: defaults, readPermissions: { FnStatus() }).showsDockIcon)
    }

    func testDemoDoesNotPersistPreference() throws {
        let suite = "olanzi-dock-demo-tests-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let model = AppModel(demo: true, defaults: defaults, readPermissions: { FnStatus() })
        model.showsDockIcon = false
        XCTAssertNil(defaults.object(forKey: "nativeShowsDockIcon"))
    }
}
