import AppKit
import TopBarTodoCore

/// 持有数据中枢与菜单栏控制器,负责在启动时装配菜单栏。
final class AppDelegate: NSObject, NSApplicationDelegate {
    let store = TodoStore()
    private var controller: StatusItemController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // 纯菜单栏 app,不在 Dock 显示(.app 里也由 Info.plist LSUIElement 保证)。
        NSApp.setActivationPolicy(.accessory)
        controller = StatusItemController(store: store)
    }
}
