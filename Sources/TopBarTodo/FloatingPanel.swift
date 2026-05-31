import AppKit
import SwiftUI
import TopBarTodoCore

/// 始终置顶、跨所有 Space、可浮在全屏 app 之上、可调整大小的无边框面板。
/// .nonactivatingPanel + becomesKeyOnlyIfNeeded:点它不抢走当前 app 焦点,但点输入框能接收键盘输入。
final class FloatingPanel: NSPanel {
    init(contentRect: NSRect) {
        super.init(
            contentRect: contentRect,
            styleMask: [.borderless, .resizable, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        isFloatingPanel = true
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        isMovableByWindowBackground = true   // 拖背景即可移动整窗
        becomesKeyOnlyIfNeeded = true
        hidesOnDeactivate = false
        animationBehavior = .utilityWindow
    }

    // 无边框窗口默认不能成为 key;放开以便文字输入。
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

/// 创建并持有悬浮面板:装配 SwiftUI 内容、折叠/展开(改窗口高度)、记忆展开时的位置与大小。
final class FloatingPanelController: NSObject, NSWindowDelegate {
    private let panel: FloatingPanel
    private let defaults = UserDefaults.standard
    private let frameKey = "floatPanelFrame.v1"

    private static let defaultSize = NSSize(width: 320, height: 420)
    private static let expandedMinHeight: CGFloat = 160
    private static let collapsedHeight: CGFloat = 56

    private var isCollapsed = false
    private var expandedHeight = defaultSize.height

    init(store: TodoStore) {
        panel = FloatingPanel(contentRect: NSRect(origin: .zero, size: Self.defaultSize))
        super.init()

        let root = FloatingRootView(store: store) { [weak self] collapsed in
            self?.setCollapsed(collapsed)
        }
        let hosting = NSHostingView(rootView: root)
        hosting.autoresizingMask = [.width, .height]
        panel.contentView = hosting

        panel.delegate = self
        panel.minSize = NSSize(width: 240, height: Self.expandedMinHeight)
        panel.maxSize = NSSize(width: 2000, height: 2000)

        restoreFrame()
        expandedHeight = panel.frame.height
        panel.orderFrontRegardless()
    }

    // MARK: - 折叠 / 展开

    private func setCollapsed(_ collapsed: Bool) {
        guard collapsed != isCollapsed else { return }
        isCollapsed = collapsed
        if collapsed {
            expandedHeight = panel.frame.height            // 记住展开高度
            panel.minSize = NSSize(width: 240, height: Self.collapsedHeight)
            panel.maxSize = NSSize(width: 2000, height: Self.collapsedHeight)  // 折叠态锁定高度
            resizeKeepingTop(to: Self.collapsedHeight)
        } else {
            panel.minSize = NSSize(width: 240, height: Self.expandedMinHeight)
            panel.maxSize = NSSize(width: 2000, height: 2000)
            resizeKeepingTop(to: expandedHeight)
        }
    }

    /// 改高度时保持顶边不动(向上折叠 / 向下展开)。
    private func resizeKeepingTop(to height: CGFloat) {
        var f = panel.frame
        let top = f.maxY
        f.size.height = height
        f.origin.y = top - height
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.22
            ctx.allowsImplicitAnimation = true
            panel.animator().setFrame(f, display: true)
        }
    }

    // MARK: - 位置/大小记忆(仅展开态)

    func windowDidResize(_ notification: Notification) { saveFrameIfExpanded() }
    func windowDidMove(_ notification: Notification) { saveFrameIfExpanded() }

    private func saveFrameIfExpanded() {
        guard !isCollapsed else { return }
        defaults.set(NSStringFromRect(panel.frame), forKey: frameKey)
    }

    private func restoreFrame() {
        if let s = defaults.string(forKey: frameKey) {
            let f = NSRectFromString(s)
            if f.width >= 240, f.height >= Self.expandedMinHeight, isOnAnyScreen(f) {
                panel.setFrame(f, display: false)
                return
            }
        }
        panel.setContentSize(Self.defaultSize)
        positionTopRight()
    }

    private func isOnAnyScreen(_ frame: NSRect) -> Bool {
        NSScreen.screens.contains { $0.visibleFrame.intersects(frame) }
    }

    private func positionTopRight() {
        guard let screen = NSScreen.main else { return }
        let visible = screen.visibleFrame
        let size = panel.frame.size
        let margin: CGFloat = 16
        panel.setFrameOrigin(NSPoint(
            x: visible.maxX - size.width - margin,
            y: visible.maxY - size.height - margin
        ))
    }
}
