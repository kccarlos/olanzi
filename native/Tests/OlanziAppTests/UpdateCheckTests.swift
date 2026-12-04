import XCTest
import OlanziCore
@testable import OlanziApp

/// 检查更新只读 GitHub 最新正式版，比较语义化版本，有新版才提示；关闭后不联网。
@MainActor
final class UpdateCheckTests: XCTestCase {
    func testVersionComparison() {
        XCTAssertTrue(AppVersion.isNewer("0.1.2", than: "0.1.1"))
        XCTAssertTrue(AppVersion.isNewer("v0.2.0", than: "0.1.10"))
        XCTAssertTrue(AppVersion.isNewer("1.0", than: "0.9.9"))
        XCTAssertFalse(AppVersion.isNewer("0.1.1", than: "0.1.1"))
        XCTAssertFalse(AppVersion.isNewer("0.1.9", than: "0.1.10"))
        XCTAssertFalse(AppVersion.isNewer("garbage", than: "0.1.1"))
        XCTAssertFalse(AppVersion.isNewer("0.2.0", than: "dev"))
    }

    func testParseSkipsDraftsAndPrereleases() throws {
        let release = #"{"tag_name":"v0.1.2","html_url":"https://github.com/kccarlos/olanzi/releases/tag/v0.1.2","draft":false,"prerelease":false}"#
        let parsed = try XCTUnwrap(UpdateCheck.parse(Data(release.utf8)))
        XCTAssertEqual(parsed.version, "0.1.2")
        XCTAssertEqual(parsed.url.absoluteString, "https://github.com/kccarlos/olanzi/releases/tag/v0.1.2")
        XCTAssertNil(UpdateCheck.parse(Data(#"{"tag_name":"v0.2.0-rc.1","html_url":"https://x","draft":false,"prerelease":true}"#.utf8)))
        XCTAssertNil(UpdateCheck.parse(Data(#"{"tag_name":"v0.2.0","html_url":"https://x","draft":true,"prerelease":false}"#.utf8)))
        XCTAssertNil(UpdateCheck.parse(Data("not json".utf8)))
    }

    func testModelPublishesNewerReleaseAndPersistsSwitch() async throws {
        let suite = "olanzi-update-tests-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let body = #"{"tag_name":"v0.9.0","html_url":"https://github.com/kccarlos/olanzi/releases/tag/v0.9.0","draft":false,"prerelease":false}"#
        let model = AppModel(demo: false, defaults: defaults, readPermissions: { FnStatus() },
                             currentVersion: "0.1.1", fetchLatestRelease: { Data(body.utf8) })
        XCTAssertTrue(model.checksForUpdates)
        await model.checkForUpdates()
        XCTAssertEqual(model.availableUpdate?.version, "0.9.0")
        model.checksForUpdates = false
        XCTAssertNil(model.availableUpdate)
        XCTAssertEqual(defaults.object(forKey: "nativeChecksForUpdates") as? Bool, false)
    }

    func testDisabledOrCurrentDoesNotOffer() async throws {
        let suite = "olanzi-update-off-tests-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set(false, forKey: "nativeChecksForUpdates")
        let fetches = Counter()
        let model = AppModel(demo: false, defaults: defaults, readPermissions: { FnStatus() },
                             currentVersion: "0.1.1", fetchLatestRelease: { fetches.increment(); return Data() })
        await model.checkForUpdates()
        XCTAssertEqual(fetches.value, 0)
        XCTAssertNil(model.availableUpdate)
        let same = #"{"tag_name":"v0.1.1","html_url":"https://x","draft":false,"prerelease":false}"#
        let current = AppModel(demo: false, defaults: UserDefaults(suiteName: suite + "-b")!, readPermissions: { FnStatus() },
                               currentVersion: "0.1.1", fetchLatestRelease: { Data(same.utf8) })
        await current.checkForUpdates()
        XCTAssertNil(current.availableUpdate)
        UserDefaults().removePersistentDomain(forName: suite + "-b")
    }
}

final class Counter: @unchecked Sendable {
    private let lock = NSLock()
    private var count = 0
    func increment() { lock.lock(); count += 1; lock.unlock() }
    var value: Int { lock.lock(); defer { lock.unlock() }; return count }
}
