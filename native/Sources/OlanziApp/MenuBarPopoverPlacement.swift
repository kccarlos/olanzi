import AppKit

/// Dock 图标只在“设置允许且主窗口可见”时出现，其余时间 app 只留在菜单栏。
enum DockIconPolicy {
    static func activationPolicy(showsDockIcon: Bool, windowVisible: Bool) -> NSApplication.ActivationPolicy {
        showsDockIcon && windowVisible ? .regular : .accessory
    }
}

/// 使用全局屏幕坐标，让整个弹窗（含箭头）位于菜单栏和刘海下方。
enum MenuBarPopoverPlacement {
    private static let gap: CGFloat = 4

    private static func safeTop(anchor: NSRect, screenFrame: NSRect, visibleFrame: NSRect,
                                safeTop: CGFloat) -> CGFloat {
        min(anchor.minY, visibleFrame.maxY, screenFrame.maxY - safeTop) - gap
    }

    static func constrainedFrame(_ frame: NSRect, anchor: NSRect, screenFrame: NSRect,
                                 visibleFrame: NSRect, safeTop: CGFloat) -> NSRect {
        let top = Self.safeTop(anchor: anchor, screenFrame: screenFrame, visibleFrame: visibleFrame, safeTop: safeTop)
        var result = frame
        result.origin.y = min(frame.maxY, top) - frame.height
        // 多屏排列时不能使用主屏的坐标；左右边界同样取图标所在屏幕。
        result.origin.x = max(visibleFrame.minX,
                              min(frame.minX, visibleFrame.maxX - frame.width))
        return result
    }

    /// 系统把弹窗顶边贴在图标底边；展示前把定位矩形向下延伸这么多，弹出后就无需再挪。
    static func downwardOffset(anchor: NSRect, screenFrame: NSRect, visibleFrame: NSRect,
                               safeTop: CGFloat) -> CGFloat {
        max(0, anchor.minY - Self.safeTop(anchor: anchor, screenFrame: screenFrame,
                                          visibleFrame: visibleFrame, safeTop: safeTop))
    }
}

/// transient 弹窗在点击图标的按下阶段就已关闭；紧随其后的同一次点击不应再把它打开。
struct PopoverToggleGate {
    private var lastClose: TimeInterval = -.infinity
    mutating func didClose(at time: TimeInterval) { lastClose = time }
    func shouldOpen(at time: TimeInterval) -> Bool { time - lastClose > 0.25 }
}

/// 弹出前按 SwiftUI 内容的实际尺寸设置弹窗大小。
@MainActor
enum PopoverSizing {
    static func fitContent(_ popover: NSPopover) {
        guard let view = popover.contentViewController?.view else { return }
        // 冷启动或隐藏期间内容变化后，preferredContentSize 可能还没更新；主动量一次。
        view.layoutSubtreeIfNeeded()
        let size = view.fittingSize
        guard size.width > 0, size.height > 0, popover.contentSize != size else { return }
        popover.contentSize = size
    }
}

/// transient 弹窗把落在菜单栏图标上的按下也当成"点到外面"而关闭。
/// 实测触控板长按松手后 15–35 ms 会补发一次这样的按下，弹窗刚出现就消失；
/// 只拦这段回声，之后在图标上的按下仍按 transient 正常关闭（随后的松开由 PopoverToggleGate 挡住重开）。
enum StatusItemClosePolicy {
    static let echoWindow: TimeInterval = 0.3

    static func shouldClose(eventType: NSEvent.EventType?, onStatusItem: Bool, sinceShown: TimeInterval) -> Bool {
        guard onStatusItem, let eventType, sinceShown < echoWindow else { return true }
        return ![.leftMouseDown, .rightMouseDown, .otherMouseDown].contains(eventType)
    }
}
