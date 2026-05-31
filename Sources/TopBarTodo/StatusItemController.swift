import AppKit
import SwiftUI
import Combine
import TopBarTodoCore

/// 装配菜单栏:NSStatusItem(自绘 + 上卷翻页)+ NSPopover(承载 SwiftUI 面板)。
/// 自适应轮播:按 store.carouselInterval 单次调度、每跳重排,条数变化时自动跟随。
final class StatusItemController: NSObject, NSPopoverDelegate {
    private let store: TodoStore
    private let statusItem: NSStatusItem
    private let content: StatusContentView
    private let popover = NSPopover()

    private var timer: Timer?
    private var cancellables = Set<AnyCancellable>()
    private var appearanceObserver: NSKeyValueObservation?

    /// 顶栏文字最长字数,超出截断。
    private let maxChars = 24

    init(store: TodoStore) {
        self.store = store
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        self.content = StatusContentView(frame: NSRect(x: 0, y: 0, width: 24, height: 22))
        super.init()

        configureButton()
        configurePopover()
        observeStore()
        observeAppearance()
        updateLabel(animated: false)
        rescheduleIfNeeded()   // 启动时数据已加载,需主动拉起轮播定时器
    }

    // MARK: - 装配

    private func configureButton() {
        guard let button = statusItem.button else { return }
        button.title = ""
        button.image = nil
        content.autoresizingMask = [.width, .height]
        content.frame = button.bounds
        button.addSubview(content)
        button.target = self
        button.action = #selector(togglePopover)
    }

    private func configurePopover() {
        popover.behavior = .transient
        popover.delegate = self
        let host = NSHostingController(rootView: TodoPanel(store: store))
        host.sizingOptions = [.preferredContentSize]   // 面板高度自适应
        popover.contentViewController = host
    }

    private func observeStore() {
        // objectWillChange 在 willSet 时触发,经主队列异步跳转后读到的是更新后的状态。
        store.objectWillChange
            .receive(on: DispatchQueue.main)
            .sink { [weak self] in self?.handleStoreChange() }
            .store(in: &cancellables)
    }

    private func observeAppearance() {
        guard let button = statusItem.button else { return }
        appearanceObserver = button.observe(\.effectiveAppearance) { [weak self] _, _ in
            DispatchQueue.main.async {
                self?.content.refreshAppearance()
                self?.applyWidth()
            }
        }
    }

    // MARK: - 轮播调度

    private func handleStoreChange() {
        updateLabel(animated: false)   // 增删改后立即反映,不翻页
        rescheduleIfNeeded()
    }

    /// 未完成 >= 2 条才需要轮播;否则停表。
    private func rescheduleIfNeeded() {
        if store.pending.count >= 2 {
            if timer == nil { scheduleNextTick() }
        } else {
            timer?.invalidate()
            timer = nil
        }
    }

    private func scheduleNextTick() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: store.carouselInterval, repeats: false) { [weak self] _ in
            self?.tick()
        }
    }

    private func tick() {
        timer = nil
        guard store.pending.count >= 2 else { return }
        store.advance()
        updateLabel(animated: true)    // 上卷翻页
        scheduleNextTick()             // 间隔随当前条数实时取
    }

    // MARK: - 渲染

    private func updateLabel(animated: Bool) {
        let text = store.currentDisplay.map { truncate($0.text) }
        content.update(text: text, animated: animated)
        applyWidth()
    }

    private func applyWidth() {
        statusItem.length = content.desiredWidth + 14   // 左右留白
    }

    private func truncate(_ s: String) -> String {
        s.count > maxChars ? String(s.prefix(maxChars)) + "…" : s
    }

    // MARK: - 弹窗

    @objc private func togglePopover() {
        if popover.isShown {
            popover.performClose(nil)
        } else if let button = statusItem.button {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .maxY)
            popover.contentViewController?.view.window?.makeKey()
        }
    }
}
