import SwiftUI
import TopBarTodoCore

/// 顶栏显示的内容:清单图标 + 当前轮播的那条未完成待办(截断);无待办时只剩图标。
struct MenuBarLabel: View {
    @ObservedObject var store: TodoStore

    private static let maxChars = 28

    private var displayText: String? {
        guard let item = store.currentDisplay else { return nil }
        if item.text.count > Self.maxChars {
            return String(item.text.prefix(Self.maxChars)) + "…"
        }
        return item.text
    }

    var body: some View {
        if let text = displayText {
            // 用 Text 内嵌 SF Symbol,顶栏可稳定渲染「图标 + 文字」。
            Text("\(Image(systemName: "checklist"))  \(text)")
        } else {
            Image(systemName: "checklist")
        }
    }
}
