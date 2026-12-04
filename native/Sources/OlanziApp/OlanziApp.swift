import AppKit
import Combine
import SwiftUI
import UserNotifications
import OlanziCore

@main
struct OlanziApp {
    @MainActor static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        withExtendedLifetime(delegate) { app.run() }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate, NSPopoverDelegate, UNUserNotificationCenterDelegate {
    private var model: AppModel!
    private var statusItem: NSStatusItem!
    private var window: NSWindow?
    private let popover = NSPopover()
    private var stopping = false
    private var menuLanguage: AppLanguage?
    private var menuLocale: String?
    private var toggleGate = PopoverToggleGate()
    private var popoverShownAt: TimeInterval = -.infinity
    private var shownStatus: MenuBarStatus?
    private var modelObserver: AnyCancellable?

    private var crashReporter: CrashReporter?
    func applicationDidFinishLaunching(_ notification: Notification) {
        // 已有一份在运行：交给它并退出，此时尚未打开设备或注册任何东西。
        if SingleInstance.yieldIfAlreadyRunning(demo: CommandLine.arguments.contains("--demo")) { exit(0) }
        crashReporter = CrashReporter()
        NSApp.setActivationPolicy(.accessory)
        // 菜单栏弹窗打开时 app 处于活跃状态，仍要显示低电量横幅。
        UNUserNotificationCenter.current().delegate = self
        model = AppModel(demo: CommandLine.arguments.contains("--demo"))
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.button?.image = VibeKeyIcon.image
        statusItem.button?.target = self
        statusItem.button?.action = #selector(togglePopover)
        popover.behavior = .transient
        popover.delegate = self
        // 展示前后都校正位置，避免动画经过菜单栏或刘海区域。
        popover.animates = false
        for name in [NSWindow.didResizeNotification, NSWindow.didMoveNotification] {
            NotificationCenter.default.addObserver(self, selector: #selector(popoverWindowGeometryChanged(_:)),
                                                   name: name, object: nil)
        }
        let hosting = NSHostingController(rootView: DriverStatusView(
            model: model, settings: { [weak self] in self?.showHome() },
            quit: { [weak self] in self?.quitApp() }))
        // 弹出前就按 SwiftUI 的实际尺寸布局，避免先以默认 346×346 显示再跳到真实大小。
        hosting.sizingOptions = [.preferredContentSize]
        popover.contentViewController = hosting
        model.didChange = { [weak self] in self?.updateMenu() }
        // 权限、电量、在线状态任一变化都刷新菜单栏图标；比较后才真正改动按钮。
        modelObserver = model.objectWillChange.sink { [weak self] _ in
            DispatchQueue.main.async { self?.updateStatusItem() }
        }
        updateMenu()
        model.start()
        let workspaceNotifications = NSWorkspace.shared.notificationCenter
        workspaceNotifications.addObserver(self, selector: #selector(systemWillSleep(_:)),
                                           name: NSWorkspace.willSleepNotification, object: nil)
        workspaceNotifications.addObserver(self, selector: #selector(systemDidWake(_:)),
                                           name: NSWorkspace.didWakeNotification, object: nil)
        let launchEvent = NSAppleEventManager.shared().currentAppleEvent
        let launchedAtLogin = launchEvent?.eventID == kAEOpenApplication &&
            launchEvent?.paramDescriptor(forKeyword: keyAEPropData)?.enumCodeValue == keyAELaunchedAsLogInItem
        if !CommandLine.arguments.contains("--background") && !launchedAtLogin { showWindow() }
    }
    func applicationDidBecomeActive(_ notification: Notification) {
        // 点菜单栏图标也会激活 app；此时强制复查会让弹窗按钮闪一下"忙碌"。
        // 只有主窗口可见（如从系统设置授权回来）才强制复查，其余只读本机授权，变化时照样会复查。
        if window?.isVisible == true { model?.refreshPermissions() } else { model?.pollPermissionsNow() }
        updateMenu()
    }
    private func updateMainMenu() {
        let mainMenu = NSMenu()
        let appItem = NSMenuItem(); let appMenu = NSMenu()
        let overview = NSMenuItem(title: model.l("设备概览"), action: #selector(togglePopover), keyEquivalent: "d")
        overview.keyEquivalentModifierMask = [.command, .shift]
        overview.target = self; appMenu.addItem(overview)
        let settings = NSMenuItem(title: model.l("设置…"), action: #selector(showSettings), keyEquivalent: ",")
        settings.target = self; appMenu.addItem(settings); appMenu.addItem(.separator())
        let quit = NSMenuItem(title: model.l("退出 Olanzi Open"), action: #selector(quitApp), keyEquivalent: "q"); quit.target = self
        appMenu.addItem(quit); appItem.submenu = appMenu; mainMenu.addItem(appItem)
        let editItem = NSMenuItem(title: model.l("编辑"), action: nil, keyEquivalent: ""); let editMenu = NSMenu(title: model.l("编辑"))
        for (title, action, key) in [("撤销", Selector(("undo:")), "z"), ("剪切", #selector(NSText.cut(_:)), "x"), ("复制", #selector(NSText.copy(_:)), "c"), ("粘贴", #selector(NSText.paste(_:)), "v"), ("全选", #selector(NSText.selectAll(_:)), "a")] {
            editMenu.addItem(withTitle: model.l(title), action: action, keyEquivalent: key)
        }
        editItem.submenu = editMenu; mainMenu.addItem(editItem); NSApp.mainMenu = mainMenu
        let windowItem = NSMenuItem(title: model.l("窗口"), action: nil, keyEquivalent: "")
        let windowMenu = NSMenu(title: model.l("窗口"))
        windowMenu.addItem(withTitle: model.l("关闭窗口"), action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        windowMenu.addItem(withTitle: model.l("最小化"), action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        windowItem.submenu = windowMenu; mainMenu.addItem(windowItem); NSApp.windowsMenu = windowMenu
    }
    private func updateMenu() {
        guard let model else { return }
        // 设置里切换 Dock 图标时立即生效。
        applyActivationPolicy()
        if menuLanguage != model.language || menuLocale != model.localizer.locale.identifier {
            menuLanguage = model.language
            menuLocale = model.localizer.locale.identifier
            updateMainMenu()
        }
        window?.title = model.demo ? model.l("Olanzi Open · 演示") : "Olanzi Open"
        updateStatusItem()
    }
    private func updateStatusItem() {
        guard let model, let button = statusItem.button else { return }
        let battery = model.online ? model.device.battery : nil
        let status = MenuBarStatus(demo: model.demo, connected: model.device.connected, online: model.device.online,
                                   pausedForInactivity: model.device.heartbeatPausedForInactivity,
                                   needsPermission: model.needsPermissionSetup,
                                   handoffFailed: model.device.controlHandoffFailed,
                                   batteryPercent: battery?.percentage, charging: battery?.isCharging)
        var summary = model.needsPermissionSetup ? model.l("需要授权") : model.status
        if model.online && !model.demo { summary += " · " + model.batteryText }
        let tip = "Olanzi Open · " + summary
        if button.toolTip != tip {
            button.toolTip = tip
            button.setAccessibilityLabel(tip)
        }
        guard status != shownStatus else { return }
        // 弹窗开着时改宽度会让箭头偏离图标；等关闭后再补上。
        let widthChanges = (status.batteryTitle == nil) != (shownStatus?.batteryTitle == nil)
        if popover.isShown && shownStatus != nil && widthChanges { return }
        shownStatus = status
        button.image = status.badge ? VibeKeyIcon.badgedImage : VibeKeyIcon.image
        button.appearsDisabled = status.dimmed
        button.title = status.batteryTitle ?? ""
        button.imagePosition = status.batteryTitle == nil ? .imageOnly : .imageLeading
        statusItem.length = status.batteryTitle == nil ? NSStatusItem.squareLength : NSStatusItem.variableLength
    }
    @objc private func togglePopover() {
        guard let button = statusItem.button else { return }
        if popover.isShown { popover.performClose(nil); return }
        guard toggleGate.shouldOpen(at: ProcessInfo.processInfo.systemUptime) else { return }
        PopoverSizing.fitContent(popover)
        popover.show(relativeTo: positioningRect(for: button), of: button, preferredEdge: .minY)
        constrainPopoverToScreen()
        popover.contentViewController?.view.window?.makeKey()
        // 弹出之后再读授权，不拖慢点击；不强制复查设备端，否则"忙碌"会让按钮闪一下。
        // 强制复查仍在 applicationDidBecomeActive（从系统设置授权回来）时进行。
        DispatchQueue.main.async { [weak self] in self?.model.pollPermissionsNow() }
    }
    func popoverDidClose(_ notification: Notification) {
        toggleGate.didClose(at: ProcessInfo.processInfo.systemUptime)
        updateStatusItem()
    }
    /// 预先把定位矩形向下延伸，让系统直接把弹窗放在菜单栏与刘海下方，而不是弹出后再挪。
    private func positioningRect(for button: NSStatusBarButton) -> NSRect {
        guard let buttonWindow = button.window else { return button.bounds }
        let anchor = buttonWindow.convertToScreen(button.convert(button.bounds, to: nil))
        guard let screen = NSScreen.screens.first(where: { $0.frame.contains(NSPoint(x: anchor.midX, y: anchor.midY)) })
                ?? buttonWindow.screen else { return button.bounds }
        let offset = MenuBarPopoverPlacement.downwardOffset(
            anchor: anchor, screenFrame: screen.frame, visibleFrame: screen.visibleFrame,
            safeTop: screen.safeAreaInsets.top)
        var rect = button.bounds
        rect.size.height += offset
        if !button.isFlipped { rect.origin.y -= offset }
        return rect
    }
    func popoverShouldClose(_ popover: NSPopover) -> Bool {
        let event = NSApp.currentEvent
        let onStatusItem = event?.window != nil && event?.window === statusItem.button?.window
        return StatusItemClosePolicy.shouldClose(eventType: event?.type, onStatusItem: onStatusItem,
                                                 sinceShown: ProcessInfo.processInfo.systemUptime - popoverShownAt)
    }
    func popoverDidShow(_ notification: Notification) {
        popoverShownAt = ProcessInfo.processInfo.systemUptime
        constrainPopoverToScreen()
    }
    @objc private func popoverWindowGeometryChanged(_ notification: Notification) {
        guard let changed = notification.object as? NSWindow,
              changed === popover.contentViewController?.view.window else { return }
        constrainPopoverToScreen()
    }
    private func constrainPopoverToScreen() {
        guard popover.isShown, let popupWindow = popover.contentViewController?.view.window,
              let button = statusItem.button, let buttonWindow = button.window else { return }
        let anchor = buttonWindow.convertToScreen(button.convert(button.bounds, to: nil))
        guard let screen = NSScreen.screens.first(where: { $0.frame.contains(NSPoint(x: anchor.midX, y: anchor.midY)) })
                ?? buttonWindow.screen else { return }
        let corrected = MenuBarPopoverPlacement.constrainedFrame(
            popupWindow.frame, anchor: anchor, screenFrame: screen.frame,
            visibleFrame: screen.visibleFrame, safeTop: screen.safeAreaInsets.top)
        // setFrame 会同步发送移动通知；位置相同就不再设置，避免递归。
        if popupWindow.frame != corrected { popupWindow.setFrame(corrected, display: true) }
    }
    private func showHome() {
        model.page = 0
        showWindow()
    }
    @objc private func showSettings() {
        model.page = 1
        showWindow()
    }
    @objc private func showWindow() {
        popover.performClose(nil)
        if window == nil {
            let created = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1000, height: 830),
                                   styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
            created.title = model.demo ? model.l("Olanzi Open · 演示") : "Olanzi Open"
            created.titlebarAppearsTransparent = true
            created.backgroundColor = NSColor(calibratedWhite: 0.115, alpha: 1)
            created.contentView = NSHostingView(rootView: ContentView(model: model))
            created.minSize = NSSize(width: 900, height: 740)
            created.isReleasedWhenClosed = false
            created.delegate = self
            created.center()
            window = created
        }
        window?.makeKeyAndOrderFront(nil)
        applyActivationPolicy()
        NSApp.activate(ignoringOtherApps: true)
    }
    /// 按设置与窗口可见性切换 Dock 图标；切换后若窗口仍在，重新激活让它留在最前。
    private func applyActivationPolicy() {
        let visible = window?.isVisible == true
        let policy = DockIconPolicy.activationPolicy(showsDockIcon: model.showsDockIcon, windowVisible: visible)
        guard NSApp.activationPolicy() != policy else { return }
        NSApp.setActivationPolicy(policy)
        if visible {
            NSApp.activate(ignoringOtherApps: true)
            window?.makeKeyAndOrderFront(nil)
        }
    }
    func windowShouldClose(_ sender: NSWindow) -> Bool {
        guard !stopping else { return true }
        // 红色关闭按钮与 Cmd-W 只隐藏窗口，保留草稿、菜单栏和独立设备线程。
        // 隐藏 Dock 图标，重新打开窗口时由 showWindow 恢复。
        sender.orderOut(nil)
        applyActivationPolicy()
        return false
    }
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                            withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound])
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool { showWindow(); return true }
    @objc private func quitApp() { NSApp.terminate(nil) }
    @objc private func systemWillSleep(_ notification: Notification) { model.suspendForSystemSleep() }
    @objc private func systemDidWake(_ notification: Notification) { model.resumeAfterSystemWake() }
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard !stopping else { return .terminateLater }
        stopping = true
        model.stop { DispatchQueue.main.async { NSApp.reply(toApplicationShouldTerminate: true) } }
        return .terminateLater
    }
}
