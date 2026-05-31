import SwiftUI
import TopBarTodoCore

/// 悬浮窗内容:复用 TodoPanel,套上毛玻璃背景 + 圆角,鼠标移开时整体变淡。
struct FloatingRootView: View {
    @ObservedObject var store: TodoStore
    @State private var hovering = false

    var body: some View {
        TodoPanel(store: store)
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(.white.opacity(0.12), lineWidth: 1)
            )
            .opacity(hovering ? 1.0 : 0.6)
            .animation(.easeInOut(duration: 0.22), value: hovering)
            .onHover { hovering = $0 }
            .padding(10)   // 给阴影/圆角留白,避免被窗口边缘裁切
    }
}
