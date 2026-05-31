import AppKit

/// 菜单栏状态项的自绘视图:把待办文字渲染成一张图作为图层内容,
/// 切换时用 CATransition 做"上卷"翻页(旧的往上滚出、新的从下滚入)。
/// 自身不接收点击(hitTest 返回 nil),交给宿主按钮处理。
final class StatusContentView: NSView {
    /// 本次渲染后,内容的理想宽度(供控制器设置 statusItem.length)。
    private(set) var desiredWidth: CGFloat = 24

    /// 无待办时的占位文字,保证状态项仍有内容可点。
    static let emptyPlaceholder = "待办"

    private var currentText: String?
    private let height: CGFloat = 18

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer?.masksToBounds = true
        layer?.contentsGravity = .center
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    /// 让点击穿透到宿主 NSStatusBarButton,由它触发 action。
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    /// 更新显示。text 为 nil/空时显示占位文字「待办」;animated 时播放上卷翻页。
    func update(text: String?, animated: Bool) {
        let display = (text?.isEmpty == false) ? text! : Self.emptyPlaceholder
        let color = currentColor()
        let image = makeImage(text: display, color: color)
        desiredWidth = image.size.width

        if animated, display != currentText {
            let t = CATransition()
            t.type = .push
            t.subtype = .fromBottom   // 新内容从下进入、旧的向上推出 = 上卷
            t.duration = 0.33
            t.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            layer?.add(t, forKey: "roll")
        }
        layer?.contents = image
        currentText = display
    }

    /// 外观变化(深浅色菜单栏切换)时重画当前内容,不带动画。
    func refreshAppearance() {
        let snapshot = currentText
        currentText = nil          // 强制重画
        update(text: snapshot, animated: false)
    }

    // MARK: - 绘制

    private func currentColor() -> NSColor {
        let match = effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) ?? .aqua
        // 菜单栏多为深色 → 白字;浅色菜单栏 → 黑字。
        return match == .darkAqua ? .white : .black
    }

    private func makeImage(text: String, color: NSColor) -> NSImage {
        let attr = NSAttributedString(string: text, attributes: [
            .font: NSFont.systemFont(ofSize: 12, weight: .regular),
            .foregroundColor: color,
        ])
        let textSize = attr.size()
        let width = max(ceil(textSize.width), 1)

        let image = NSImage(size: NSSize(width: width, height: height))
        image.lockFocus()
        attr.draw(at: NSPoint(x: 0, y: (height - textSize.height) / 2))
        image.unlockFocus()
        return image
    }
}
