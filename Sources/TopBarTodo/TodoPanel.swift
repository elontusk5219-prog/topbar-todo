import SwiftUI
import AppKit
import TopBarTodoCore

/// 悬浮面板内容:标题(带折叠箭头)、添加行、列表(勾选/删除)、底部开关与退出。
/// 折叠时只保留标题行;宽高由所在窗口决定(不再固定宽度)。
struct TodoPanel: View {
    @ObservedObject var store: TodoStore
    @Binding var collapsed: Bool
    @StateObject private var launch = LaunchAtLogin()
    @State private var newText: String = ""

    private var sortedItems: [TodoItem] {
        store.items.sorted { $0.createdAt < $1.createdAt }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            if !collapsed {
                Divider()
                addRow
                Divider()
                list
                Divider()
                footer
            }
        }
        .frame(minWidth: 240, maxWidth: .infinity)
    }

    private var header: some View {
        HStack(spacing: 8) {
            Button(action: { collapsed.toggle() }) {
                Image(systemName: "chevron.down")
                    .font(.system(size: 11, weight: .semibold))
                    .rotationEffect(.degrees(collapsed ? -90 : 0))
                    .foregroundStyle(.secondary)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help(collapsed ? "展开" : "折叠")

            Text("待办").font(.headline)
            Spacer()
            Text("\(store.pending.count) 待完成")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }

    private var addRow: some View {
        HStack(spacing: 6) {
            TextField("添加待办…", text: $newText)
                .textFieldStyle(.plain)
                .onSubmit(submit)
            Button(action: submit) {
                Image(systemName: "plus.circle.fill")
                    .foregroundStyle(canSubmit ? Color.accentColor : Color.secondary)
            }
            .buttonStyle(.plain)
            .disabled(!canSubmit)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }

    private var list: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                if store.items.isEmpty {
                    Text("还没有待办,在上面添加一条吧")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.vertical, 16)
                } else {
                    ForEach(sortedItems) { item in
                        row(item)
                        Divider()
                    }
                }
            }
        }
        .frame(maxHeight: .infinity)
    }

    private func row(_ item: TodoItem) -> some View {
        HStack(spacing: 8) {
            Button(action: { store.toggle(item.id) }) {
                Image(systemName: item.isDone ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(item.isDone ? Color.accentColor : Color.secondary)
            }
            .buttonStyle(.plain)

            Text(item.text)
                .strikethrough(item.isDone)
                .foregroundStyle(item.isDone ? Color.secondary : Color.primary)
                .frame(maxWidth: .infinity, alignment: .leading)

            Button(action: { store.delete(item.id) }) {
                Image(systemName: "xmark")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .contentShape(Rectangle())
    }

    private var footer: some View {
        HStack {
            Toggle("开机自启", isOn: Binding(
                get: { launch.isEnabled },
                set: { launch.setEnabled($0) }
            ))
            .toggleStyle(.checkbox)
            .font(.caption)
            Spacer()
            Button("退出") { NSApplication.shared.terminate(nil) }
                .buttonStyle(.plain)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }

    private var canSubmit: Bool {
        !newText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func submit() {
        store.add(newText)
        newText = ""
    }
}
