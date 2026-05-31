import AppKit
import SwiftUI
import TopBarTodoCore

/// 始终置顶、跨所有 Space、可浮在全屏 app 之上的无边框面板。
/// 用 .nonactivatingPanel + becomesKeyOnlyIfNeeded:点它不会激活本 app / 抢走你当前 app 的焦点,
/// 但点输入框时面板能成为 key 接收键盘输入。
final class FloatingPanel: NSPanel {
    init(contentRect: NSRect) {
        super.init(
            contentRect: contentRect,
            styleMask: [.borderless, .nonactivatingPanel],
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

/// 创建并持有悬浮面板,装配 SwiftUI 内容、记忆位置、首启定位到右上角。
final class FloatingPanelController {
    private let panel: FloatingPanel
    private let autosaveName = "TopBarTodoFloatPanelV3"
    private static let panelSize = NSSize(width: 320, height: 420)

    init(store: TodoStore) {
        // 固定尺寸:用 NSHostingView 当 contentView(设 contentViewController 会让窗口缩到
        // ScrollView 那个近乎为 0 的 fitting size,把面板压扁)。
        panel = FloatingPanel(contentRect: NSRect(origin: .zero, size: Self.panelSize))

        let hosting = NSHostingView(rootView: FloatingRootView(store: store))
        hosting.autoresizingMask = [.width, .height]
        panel.contentView = hosting

        // 只记忆位置:还原后强制回固定尺寸,避免历史坏 frame 把窗口压小。
        let hadSavedFrame = panel.setFrameUsingName(autosaveName)
        panel.setFrameAutosaveName(autosaveName)
        panel.setContentSize(Self.panelSize)
        if !hadSavedFrame || !isOnAnyScreen(panel.frame) { positionTopRight() }

        panel.orderFrontRegardless()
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
