import SwiftUI
import TopBarTodoCore

/// 悬浮窗内容:复用 TodoPanel,套上毛玻璃背景 + 圆角,鼠标移开时整体变淡。
/// 折叠状态由这里持有,变化时通过 onCollapsedChange 通知控制器调整窗口高度。
struct FloatingRootView: View {
    @ObservedObject var store: TodoStore
    var onCollapsedChange: (Bool) -> Void

    @State private var collapsed = false
    @State private var hovering = false

    var body: some View {
        TodoPanel(store: store, collapsed: $collapsed)
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(.white.opacity(0.12), lineWidth: 1)
            )
            .opacity(hovering ? 1.0 : 0.6)
            .animation(.easeInOut(duration: 0.22), value: hovering)
            .onHover { hovering = $0 }
            .onChange(of: collapsed) { _, newValue in onCollapsedChange(newValue) }
            .padding(10)   // 给阴影/圆角留白,避免被窗口边缘裁切
    }
}
