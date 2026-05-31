import Foundation
import Combine

/// 应用的逻辑中枢:持有待办列表、负责增删改、持久化,以及顶栏轮播下标的推进。
/// 不依赖任何 UI;轮播的"何时切"由外部(StatusItemController)按 `carouselInterval` 调度。
public final class TodoStore: ObservableObject {
    /// 全部待办(含已完成),按加入顺序保存。
    @Published public private(set) var items: [TodoItem] = []
    /// 顶栏当前轮播到第几条(对 `pending` 取下标)。
    @Published public var displayIndex: Int = 0

    private let defaults: UserDefaults
    private let storageKey = "todos.v1"

    /// - Parameter defaults: 持久化用的 UserDefaults,测试可注入独立 suite。
    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        load()
    }

    // MARK: - 派生数据

    /// 未完成项,按创建时间升序——顶栏只轮播这些。
    public var pending: [TodoItem] {
        items.filter { !$0.isDone }.sorted { $0.createdAt < $1.createdAt }
    }

    /// 顶栏当前应显示的那条;无未完成项时为 nil。
    public var currentDisplay: TodoItem? {
        let p = pending
        guard !p.isEmpty else { return nil }
        return p[displayIndex % p.count]
    }

    /// 轮播间隔:整轮时长大致固定(~12s),按未完成条数均摊,钳在 2~6 秒。
    /// 条多看得快、条少不催。
    public var carouselInterval: TimeInterval {
        let n = pending.count
        guard n > 0 else { return 6 }
        return min(6, max(2, 12.0 / Double(n)))
    }

    // MARK: - 变更

    public func add(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        items.append(TodoItem(text: trimmed))
        save()
    }

    public func toggle(_ id: UUID) {
        guard let idx = items.firstIndex(where: { $0.id == id }) else { return }
        items[idx].isDone.toggle()
        clampDisplayIndex()
        save()
    }

    public func delete(_ id: UUID) {
        items.removeAll { $0.id == id }
        clampDisplayIndex()
        save()
    }

    // MARK: - 轮播

    /// 推进到下一条未完成项,到末尾回绕;无未完成项时归零。
    public func advance() {
        let count = pending.count
        guard count > 0 else { displayIndex = 0; return }
        displayIndex = (displayIndex + 1) % count
    }

    private func clampDisplayIndex() {
        let count = pending.count
        if count == 0 {
            displayIndex = 0
        } else if displayIndex >= count {
            displayIndex %= count
        }
    }

    // MARK: - 持久化

    private func save() {
        if let data = try? JSONEncoder().encode(items) {
            defaults.set(data, forKey: storageKey)
        }
    }

    private func load() {
        guard let data = defaults.data(forKey: storageKey),
              let decoded = try? JSONDecoder().decode([TodoItem].self, from: data) else {
            return
        }
        items = decoded
    }
}
