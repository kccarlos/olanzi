import AppKit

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
