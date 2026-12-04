import XCTest
@testable import OlanziCore

/// 记录 worker 线程的 run loop；pump 故意不转 run loop，只模拟查询之外的空闲时段。
private final class RunLoopFixture: DeviceTransport, @unchecked Sendable {
    private let lock = NSLock()
    private var loop: CFRunLoop?
    var onPump: (() -> Void)?
    var onKeyEvent: ((VendorKeyEvent) -> Void)?
    var heartbeatEnabled = false
    var lastHeartbeat: Date? { nil }
    var workerLoop: CFRunLoop? { lock.withLock { loop } }
    func open() throws { lock.withLock { loop = CFRunLoopGetCurrent() } }
    func close() {}
    func setSoftwareOnline(_ online: Bool) throws {}
    func pump(for duration: TimeInterval) throws { onPump?() }
    func queryOnline() throws -> Bool { true }
    func readBattery() throws -> DeviceBattery { DeviceBattery(millivolts: 3900, percentage: 80, isCharging: false) }
    func readKey(index: Int) throws -> KeyBinding {
        KeyBinding(index: index, entries: [KeyEntry(code: DeviceProtocol.defaultCodes[index])])
    }
    func writeKey(index: Int, code: UInt8) throws {}
}

final class WorkerRunLoopTests: XCTestCase {
    /// HID 输入回调挂在 worker 的 run loop 上；空闲等待期间必须照常派发，不能等下一轮 pump。
    func testIdleWorkerServicesRunLoopSourcesPromptly() throws {
        let transport = RunLoopFixture()
        let service = NativeDeviceService(demo: false, transportFactory: { transport },
            loadHostKeymap: { .defaultKeymap }, saveHostKeymap: { _ in },
            bridgeFactory: { VendorKeyBridge(permissions: { (true, true) }, emit: { _, _, _ in }) },
            onChange: { _ in })
        service.start()
        defer {
            let stopped = expectation(description: "服务结束")
            service.stop { stopped.fulfill() }
            wait(for: [stopped], timeout: 2)
        }
        let deadline = Date(timeIntervalSinceNow: 2)
        while transport.workerLoop == nil && Date() < deadline { usleep(1000) }
        let loop = try XCTUnwrap(transport.workerLoop)
        // 等 worker 进入空闲等待后再投递，模拟按键报文到达。
        usleep(100_000)
        for _ in 0..<5 {
            let handled = expectation(description: "run loop 回调已执行")
            let posted = ProcessInfo.processInfo.systemUptime
            var delay: TimeInterval = 0
            CFRunLoopPerformBlock(loop, CFRunLoopMode.defaultMode.rawValue) {
                delay = ProcessInfo.processInfo.systemUptime - posted
                handled.fulfill()
            }
            CFRunLoopWakeUp(loop)
            wait(for: [handled], timeout: 1)
            XCTAssertLessThan(delay, 0.02, "空闲时 run loop 回调延迟 \(Int(delay * 1000)) ms")
            usleep(30_000)
        }
    }
}
