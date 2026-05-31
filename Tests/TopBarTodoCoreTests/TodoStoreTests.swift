import XCTest
@testable import TopBarTodoCore

final class TodoStoreTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!

    override func setUp() {
        super.setUp()
        suiteName = "test.topbartodo.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    private func makeStore() -> TodoStore {
        TodoStore(defaults: defaults)
    }

    private func seed(_ items: [TodoItem]) {
        defaults.set(try! JSONEncoder().encode(items), forKey: "todos.v1")
    }

    func testAddIgnoresBlankAndTrims() {
        let store = makeStore()
        store.add("   ")
        store.add("\n\t")
        XCTAssertTrue(store.items.isEmpty)

        store.add("  买牛奶  ")
        XCTAssertEqual(store.items.count, 1)
        XCTAssertEqual(store.items.first?.text, "买牛奶")
        XCTAssertEqual(store.items.first?.isDone, false)
    }

    func testToggleFlipsOnlyTarget() {
        let store = makeStore()
        store.add("a")
        store.add("b")
        let a = store.items[0].id

        store.toggle(a)
        XCTAssertTrue(store.items[0].isDone)
        XCTAssertFalse(store.items[1].isDone)

        store.toggle(a)
        XCTAssertFalse(store.items[0].isDone)
    }

    func testDeleteRemovesById() {
        let store = makeStore()
        store.add("a")
        store.add("b")
        let a = store.items[0].id

        store.delete(a)
        XCTAssertEqual(store.items.map(\.text), ["b"])
    }

    func testPersistenceRoundTrip() {
        let store = makeStore()
        store.add("持久化")
        store.toggle(store.items[0].id)

        let restored = makeStore()
        XCTAssertEqual(restored.items.count, 1)
        XCTAssertEqual(restored.items.first?.text, "持久化")
        XCTAssertEqual(restored.items.first?.isDone, true)
    }

    func testPendingExcludesDoneAndSortsByCreatedAt() {
        let base = Date(timeIntervalSince1970: 1000)
        seed([
            TodoItem(text: "晚", isDone: false, createdAt: base.addingTimeInterval(30)),
            TodoItem(text: "早", isDone: false, createdAt: base.addingTimeInterval(10)),
            TodoItem(text: "完成的", isDone: true, createdAt: base.addingTimeInterval(20)),
        ])
        let store = makeStore()
        XCTAssertEqual(store.pending.map(\.text), ["早", "晚"])
    }

    func testAdvanceCyclesPendingAndWraps() {
        let base = Date(timeIntervalSince1970: 1000)
        seed([
            TodoItem(text: "1", isDone: false, createdAt: base.addingTimeInterval(10)),
            TodoItem(text: "2", isDone: false, createdAt: base.addingTimeInterval(20)),
            TodoItem(text: "完成的", isDone: true, createdAt: base.addingTimeInterval(15)),
        ])
        let store = makeStore()
        XCTAssertEqual(store.currentDisplay?.text, "1")
        store.advance()
        XCTAssertEqual(store.currentDisplay?.text, "2")
        store.advance()
        XCTAssertEqual(store.currentDisplay?.text, "1")
    }

    func testEmptyPendingHasNoDisplayAndAdvanceIsSafe() {
        let store = makeStore()
        XCTAssertNil(store.currentDisplay)
        store.advance()
        XCTAssertNil(store.currentDisplay)
        XCTAssertEqual(store.displayIndex, 0)
    }

    func testCompletingAllLeavesNoDisplay() {
        let store = makeStore()
        store.add("唯一一条")
        XCTAssertNotNil(store.currentDisplay)
        store.toggle(store.items[0].id)
        XCTAssertNil(store.currentDisplay)
    }

    func testCarouselIntervalAdaptsToPendingCountAndClamps() {
        func interval(pending: Int) -> TimeInterval {
            let base = Date(timeIntervalSince1970: 1000)
            let items = (0..<pending).map {
                TodoItem(text: "\($0)", isDone: false, createdAt: base.addingTimeInterval(Double($0)))
            }
            defaults.set(try! JSONEncoder().encode(items), forKey: "todos.v1")
            return makeStore().carouselInterval
        }
        XCTAssertEqual(interval(pending: 0), 6, accuracy: 0.001)   // 空:用默认上限
        XCTAssertEqual(interval(pending: 1), 6, accuracy: 0.001)   // 12/1 钳到 6
        XCTAssertEqual(interval(pending: 2), 6, accuracy: 0.001)   // 12/2
        XCTAssertEqual(interval(pending: 3), 4, accuracy: 0.001)   // 12/3
        XCTAssertEqual(interval(pending: 4), 3, accuracy: 0.001)   // 12/4
        XCTAssertEqual(interval(pending: 6), 2, accuracy: 0.001)   // 12/6
        XCTAssertEqual(interval(pending: 12), 2, accuracy: 0.001)  // 12/12 钳到 2(下限)
    }
}
