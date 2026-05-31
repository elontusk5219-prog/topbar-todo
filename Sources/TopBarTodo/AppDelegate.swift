import AppKit
import TopBarTodoCore

/// 持有数据中枢与悬浮面板,启动时拉起悬浮窗。
final class AppDelegate: NSObject, NSApplicationDelegate {
    let store = TodoStore()
    private var floating: FloatingPanelController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // 纯悬浮 app,不在 Dock 显示(.app 里也由 Info.plist LSUIElement 保证)。
        NSApp.setActivationPolicy(.accessory)
        floating = FloatingPanelController(store: store)
    }
}
