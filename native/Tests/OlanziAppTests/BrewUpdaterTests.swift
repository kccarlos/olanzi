import XCTest
@testable import OlanziApp

/// 一键更新：只有确认是 Homebrew 安装的副本才调用 brew；其余情况退回打开发布页。
final class BrewUpdaterTests: XCTestCase {
    func testDetectsHomebrewInstallOnAppleSilicon() {
        let files: Set<String> = ["/opt/homebrew/bin/brew", "/opt/homebrew/Caskroom/olanzi-open"]
        let brew = BrewUpdater.locate(bundlePath: "/Applications/Olanzi Open.app", fileExists: files.contains)
        XCTAssertEqual(brew, "/opt/homebrew/bin/brew")
    }

    func testIgnoresCopiesOutsideApplicationsOrWithoutCask() {
        let files: Set<String> = ["/opt/homebrew/bin/brew", "/opt/homebrew/Caskroom/olanzi-open"]
        XCTAssertNil(BrewUpdater.locate(bundlePath: "/Volumes/Ext/project/olanzi/build/Olanzi Open.app", fileExists: files.contains))
        XCTAssertNil(BrewUpdater.locate(bundlePath: "/Applications/Olanzi Open.app",
                                        fileExists: ["/opt/homebrew/bin/brew"].contains))
        XCTAssertNil(BrewUpdater.locate(bundlePath: "/Applications/Olanzi Open.app", fileExists: { _ in false }))
    }

    func testScriptRefreshesTapUpgradesAndAlwaysReopens() {
        let script = BrewUpdater.script(brew: "/opt/homebrew/bin/brew", log: "/tmp/update.log",
                                        bundleID: "com.github.kccarlos.olanzi-open", parentPID: 42)
        XCTAssertTrue(script.contains("while kill -0 42"))
        XCTAssertTrue(script.contains("pull --ff-only"))
        XCTAssertTrue(script.contains("HOMEBREW_NO_AUTO_UPDATE=1"))
        XCTAssertTrue(script.contains("upgrade --cask kccarlos/tap/olanzi-open"))
        XCTAssertTrue(script.contains("/tmp/update.log"))
        // 升级失败也要重新打开（旧版），不能让用户的驱动就此消失。
        XCTAssertTrue(script.hasSuffix("open -b com.github.kccarlos.olanzi-open\n"))
        XCTAssertFalse(script.contains("&& open"))
    }
}
