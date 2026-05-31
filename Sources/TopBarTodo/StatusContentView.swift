import AppKit

/// 菜单栏状态项的自绘视图:把"清单图标 + 文字"渲染成一张图作为图层内容,
/// 切换时用 CATransition 做"上卷"翻页(旧的往上滚出、新的从下滚入)。
/// 自身不接收点击(hitTest 返回 nil),交给宿主按钮处理。
final class StatusContentView: NSView {
    /// 本次渲染后,内容的理想宽度(供控制器设置 statusItem.length)。
    private(set) var desiredWidth: CGFloat = 24

    private var currentText: String?
    private let height: CGFloat = 18
    private let iconTextGap: CGFloat = 4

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

    /// 更新显示。text 为 nil 时只画图标(空列表态);animated 时播放上卷翻页。
    func update(text: String?, animated: Bool) {
        let color = currentColor()
        let image = makeImage(text: text, color: color)
        desiredWidth = image.size.width

        if animated, text != currentText {
            let t = CATransition()
            t.type = .push
            t.subtype = .fromBottom   // 新内容从下进入、旧的向上推出 = 上卷
            t.duration = 0.33
            t.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            layer?.add(t, forKey: "roll")
        }
        layer?.contents = image
        currentText = text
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

    private func makeImage(text: String?, color: NSColor) -> NSImage {
        let symbol = tintedSymbol(color)
        let symbolSize = symbol.size

        let attr: NSAttributedString? = text.map {
            NSAttributedString(string: $0, attributes: [
                .font: NSFont.systemFont(ofSize: 13, weight: .regular),
                .foregroundColor: color,
            ])
        }
        let textSize = attr?.size() ?? .zero
        let gap = attr == nil ? 0 : iconTextGap
        let width = ceil(symbolSize.width + gap + textSize.width)

        let image = NSImage(size: NSSize(width: max(width, 1), height: height))
        image.lockFocus()
        symbol.draw(
            at: NSPoint(x: 0, y: (height - symbolSize.height) / 2),
            from: .zero, operation: .sourceOver, fraction: 1
        )
        if let attr {
            attr.draw(at: NSPoint(x: symbolSize.width + gap, y: (height - textSize.height) / 2))
        }
        image.unlockFocus()
        return image
    }

    private func tintedSymbol(_ color: NSColor) -> NSImage {
        let config = NSImage.SymbolConfiguration(pointSize: 13, weight: .regular)
        let base = NSImage(systemSymbolName: "checklist", accessibilityDescription: "待办")?
            .withSymbolConfiguration(config) ?? NSImage()
        let tinted = NSImage(size: base.size, flipped: false) { rect in
            base.draw(in: rect)
            color.set()
            rect.fill(using: .sourceAtop)
            return true
        }
        return tinted
    }
}
