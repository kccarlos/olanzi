import XCTest
@testable import OlanziApp

/// 两份副本（brew 安装版与本地构建）同时运行会争抢设备与权限：后启动的一份把前台交给已运行的那份并退出。
final class SingleInstanceTests: XCTestCase {
    func testYieldsToAnotherRunningCopy() {
        XCTAssertEqual(SingleInstance.handoffTarget(selfPID: 20, running: [(10, URL(fileURLWithPath: "/Applications/Olanzi Open.app")), (20, nil)],
                                                    demo: false),
                       URL(fileURLWithPath: "/Applications/Olanzi Open.app"))
    }

    func testRunsWhenAlone() {
        XCTAssertNil(SingleInstance.handoffTarget(selfPID: 20, running: [(20, nil)], demo: false))
        XCTAssertNil(SingleInstance.handoffTarget(selfPID: 20, running: [], demo: false))
    }

    func testDemoNeverYieldsBecauseItDoesNotTouchTheDevice() {
        XCTAssertNil(SingleInstance.handoffTarget(selfPID: 20, running: [(10, URL(fileURLWithPath: "/x.app"))], demo: true))
    }
}
