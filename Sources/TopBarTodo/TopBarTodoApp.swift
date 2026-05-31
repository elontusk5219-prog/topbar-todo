import SwiftUI

@main
struct TopBarTodoApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        // 菜单栏由 AppDelegate 装配;这里只需要一个合法的(且不会显示的)场景。
        Settings { EmptyView() }
    }
}
