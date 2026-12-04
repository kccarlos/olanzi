import XCTest
import SwiftUI
@testable import OlanziApp

final class MenuBarPopoverPlacementTests: XCTestCase {
    func testNotchedDisplayKeepsEntirePopoverBelowMenuBar() {
        let screen = NSRect(x: 0, y: 0, width: 1512, height: 982)
        let result = MenuBarPopoverPlacement.constrainedFrame(
            NSRect(x: 1200, y: 450, width: 406, height: 554),
            anchor: NSRect(x: 1380, y: 950, width: 24, height: 32),
            screenFrame: screen, visibleFrame: NSRect(x: 0, y: 65, width: 1512, height: 884), safeTop: 32)
        XCTAssertEqual(result.maxY, 945)
        XCTAssertEqual(result.maxX, 1512)
        XCTAssertEqual(result.size, NSSize(width: 406, height: 554))
    }

    func testHiddenMenuBarStillRespectsNotch() {
        let screen = NSRect(x: 0, y: 0, width: 1512, height: 982)
        let result = MenuBarPopoverPlacement.constrainedFrame(
            NSRect(x: 400, y: 500, width: 406, height: 554),
            anchor: NSRect(x: 500, y: 960, width: 24, height: 22),
            screenFrame: screen, visibleFrame: screen, safeTop: 32)
        XCTAssertEqual(result.maxY, 946)
    }

    func testExternalDisplayUsesItsOwnOriginAndMenuBar() {
        let screen = NSRect(x: -1920, y: 982, width: 1920, height: 1080)
        let result = MenuBarPopoverPlacement.constrainedFrame(
            NSRect(x: -1980, y: 1550, width: 406, height: 554),
            anchor: NSRect(x: -1900, y: 2038, width: 24, height: 24),
            screenFrame: screen, visibleFrame: screen, safeTop: 0)
        XCTAssertEqual(result.maxY, 2034)
        XCTAssertEqual(result.minX, -1920)
    }

    func testAlreadySafeFrameDoesNotMoveAgain() {
        let screen = NSRect(x: 0, y: 0, width: 1512, height: 982)
        let frame = NSRect(x: 600, y: 300, width: 406, height: 554)
        let result = MenuBarPopoverPlacement.constrainedFrame(
            frame, anchor: NSRect(x: 700, y: 950, width: 24, height: 32),
            screenFrame: screen, visibleFrame: screen, safeTop: 32)
        XCTAssertEqual(result, frame)
    }
}

final class MenuBarPopoverOpeningTests: XCTestCase {
    /// 实测：系统把弹窗顶边贴在图标底边 1054，菜单栏底边 1050；展示前就应让出 8 pt，避免弹出后再跳。
    func testDownwardOffsetMatchesPostShowCorrection() {
        let screen = NSRect(x: 0, y: 0, width: 1920, height: 1080)
        let anchor = NSRect(x: 1319, y: 1054, width: 22, height: 22)
        let visible = NSRect(x: 0, y: 0, width: 1920, height: 1050)
        let offset = MenuBarPopoverPlacement.downwardOffset(anchor: anchor, screenFrame: screen,
                                                            visibleFrame: visible, safeTop: 0)
        XCTAssertEqual(offset, 8)
        let shown = NSRect(x: 1157, y: anchor.minY - offset - 578, width: 406, height: 578)
        let corrected = MenuBarPopoverPlacement.constrainedFrame(shown, anchor: anchor, screenFrame: screen,
                                                                 visibleFrame: visible, safeTop: 0)
        XCTAssertEqual(corrected, shown)
    }

    /// 菜单栏与刘海都不挡时，只让出固定的 4 pt 间隙。
    func testUnobstructedAnchorOnlyKeepsGap() {
        let screen = NSRect(x: 0, y: 0, width: 1512, height: 982)
        XCTAssertEqual(MenuBarPopoverPlacement.downwardOffset(
            anchor: NSRect(x: 700, y: 900, width: 24, height: 24), screenFrame: screen,
            visibleFrame: screen, safeTop: 0), 4)
    }

    /// 弹窗为 transient：点图标时按下先关掉它，随后的动作不能立刻又打开，造成闪一下。
    func testClickThatClosedPopoverDoesNotReopenIt() {
        var gate = PopoverToggleGate()
        gate.didClose(at: 10)
        XCTAssertFalse(gate.shouldOpen(at: 10.05))
        XCTAssertTrue(gate.shouldOpen(at: 10.5))
        XCTAssertTrue(PopoverToggleGate().shouldOpen(at: 0))
    }
}

final class MenuBarStatusTests: XCTestCase {
    private func status(connected: Bool = true, online: Bool? = true, paused: Bool = false,
                        permission: Bool = false, handoff: Bool = false,
                        battery: Int? = 80, charging: Bool? = false) -> MenuBarStatus {
        MenuBarStatus(demo: false, connected: connected, online: online, pausedForInactivity: paused,
                      needsPermission: permission, handoffFailed: handoff,
                      batteryPercent: battery, charging: charging)
    }

    func testReadyDeviceShowsPlainIcon() {
        let ready = status()
        XCTAssertEqual(ready.kind, .ready)
        XCTAssertFalse(ready.dimmed)
        XCTAssertFalse(ready.badge)
        XCTAssertNil(ready.batteryTitle)
    }

    func testUnavailableStatesDimTheIcon() {
        XCTAssertEqual(status(connected: false).kind, .noReceiver)
        XCTAssertEqual(status(online: false).kind, .offline)
        XCTAssertEqual(status(online: nil).kind, .offline)
        XCTAssertEqual(status(paused: true).kind, .paused)
        for value in [status(connected: false), status(online: false), status(paused: true)] {
            XCTAssertTrue(value.dimmed)
            XCTAssertNil(value.batteryTitle)
        }
    }

    func testProblemsThatBreakInputShowBadge() {
        XCTAssertEqual(status(permission: true).kind, .attention)
        XCTAssertEqual(status(connected: false, permission: true).kind, .attention)
        XCTAssertEqual(status(handoff: true).kind, .attention)
        XCTAssertTrue(status(handoff: true).badge)
        XCTAssertFalse(status(handoff: true).dimmed)
    }

    func testLowBatteryShowsPercentUnlessCharging() {
        XCTAssertEqual(status(battery: 15).batteryTitle, "15%")
        XCTAssertEqual(status(battery: 20).batteryTitle, "20%")
        XCTAssertNil(status(battery: 21).batteryTitle)
        XCTAssertNil(status(battery: 15, charging: true).batteryTitle)
        XCTAssertNil(status(battery: nil).batteryTitle)
    }

    func testDemoIsReady() {
        let demo = MenuBarStatus(demo: true, connected: false, online: nil, pausedForInactivity: false,
                                 needsPermission: true, handoffFailed: false, batteryPercent: nil, charging: nil)
        XCTAssertEqual(demo.kind, .ready)
    }
}

@MainActor
final class PopoverSizingTests: XCTestCase {
    /// 实测：首次弹出时 SwiftUI 尚未上报尺寸，NSPopover 先用默认 346×346 显示再跳到真实大小。
    func testFitContentSizesPopoverBeforeFirstShow() {
        let popover = NSPopover()
        let hosting = NSHostingController(rootView: Color.red.frame(width: 380, height: 512))
        hosting.sizingOptions = [.preferredContentSize]
        popover.contentViewController = hosting
        PopoverSizing.fitContent(popover)
        XCTAssertEqual(popover.contentSize, NSSize(width: 380, height: 512))
    }
}

final class StatusItemClosePolicyTests: XCTestCase {
    /// 实测：长按松手打开弹窗后 15–35 ms 会补发一次落在图标上的按下，transient 弹窗随即关闭。
    func testEchoMouseDownRightAfterShowDoesNotDismiss() {
        XCTAssertFalse(StatusItemClosePolicy.shouldClose(eventType: .leftMouseDown, onStatusItem: true, sinceShown: 0.034))
        XCTAssertFalse(StatusItemClosePolicy.shouldClose(eventType: .leftMouseDown, onStatusItem: true, sinceShown: 0.015))
    }

    /// 实测：用户再点图标关闭发生在弹出数百毫秒之后，必须照常关闭。
    func testLaterClickOnStatusItemStillDismisses() {
        XCTAssertTrue(StatusItemClosePolicy.shouldClose(eventType: .leftMouseDown, onStatusItem: true, sinceShown: 0.6))
    }

    func testOtherCloseRequestsStillDismiss() {
        XCTAssertTrue(StatusItemClosePolicy.shouldClose(eventType: .leftMouseUp, onStatusItem: true, sinceShown: 0.01))
        XCTAssertTrue(StatusItemClosePolicy.shouldClose(eventType: .leftMouseDown, onStatusItem: false, sinceShown: 0.01))
        XCTAssertTrue(StatusItemClosePolicy.shouldClose(eventType: .keyDown, onStatusItem: false, sinceShown: 0.01))
        XCTAssertTrue(StatusItemClosePolicy.shouldClose(eventType: nil, onStatusItem: false, sinceShown: 0.01))
    }
}
