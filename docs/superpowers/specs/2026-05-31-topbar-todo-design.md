# TopBar Todo — 设计文档

> 日期:2026-05-31
> 状态:已确认,待写实现计划

## 目标

一个常驻 macOS 菜单栏(顶栏)的待办备忘录:

- 顶栏每隔几秒**自动轮播**显示一条未完成待办。
- 点击菜单栏图标**展开面板**,看完整列表。
- 能**添加**新待办、**勾选完成**、删除。
- 完成项**加删除线保留**(可取消完成),顶栏不再轮播它。

非目标(YAGNI,本期不做):多列表/分类、提醒通知、到期时间、拖拽排序、iCloud 同步、富文本。

## 技术与运行方式

- 原生 **SwiftUI**,核心场景用 `MenuBarExtra`,样式 `.menuBarExtraStyle(.window)`,这样点开是一个**自定义面板**(可放输入框、勾选框、删除按钮),而不是系统原生菜单。
- 工程用 **Swift Package Manager** 组织:
  - `TopBarTodoCore`(library target):纯逻辑,无 UI。`swift test` 打这里。
  - `TopBarTodo`(executable target):SwiftUI App + 视图,依赖 Core。
  - `TopBarTodoCoreTests`(test target)。
- `build.sh`:`swift build -c release` 后把产物包成真正的 `.app`(写 `Info.plist`:`LSUIElement=true` 隐藏 Dock 图标、设 `CFBundleIdentifier`),并 ad-hoc 签名(`codesign --force --deep --sign -`),双击即用。
- 只依赖 **Xcode 命令行工具**(已确认本机 Swift 6.2.4 / target macOS 26),不引入 xcodegen 等额外工具。
- 图标统一用 **SF Symbols**(矢量,非 emoji)。

## 模块划分

每个单元单一职责、接口清晰、可独立理解和测试。

### `TodoItem`(Core)
Codable struct:

| 字段 | 类型 | 说明 |
|---|---|---|
| `id` | `UUID` | 稳定标识 |
| `text` | `String` | 待办内容 |
| `isDone` | `Bool` | 是否完成 |
| `createdAt` | `Date` | 创建时间,用于排序 |

### `TodoStore`(Core,`ObservableObject`)
应用的逻辑中枢,无任何 UI 依赖。

- `@Published var items: [TodoItem]`
- `@Published var displayIndex: Int` — 顶栏当前轮播到第几条(对未完成项的下标)
- 方法:
  - `add(_ text: String)` — 去首尾空白,空串忽略,否则追加一条 `isDone=false` 的项;落盘。
  - `toggle(_ id: UUID)` — 翻转该项 `isDone`;落盘。
  - `delete(_ id: UUID)` — 按 id 删除;落盘。
- 计算属性:`var pending: [TodoItem]` — 未完成项(按 `createdAt`)。
- 持久化:每次变更后把 `items` 编码为 JSON 写入 **UserDefaults**(key `todos.v1`);初始化时读取恢复。
- 轮播:内部 `Timer`(每 **4 秒**)调用 `advance()`,把 `displayIndex` 在 `pending` 范围内 `+1` 取模;`pending` 为空时不前进。
- `var currentDisplay: TodoItem?` — `pending` 为空返回 `nil`,否则返回 `pending[displayIndex % pending.count]`。

### `MenuBarLabel`(executable,View)
- 有当前项:`[清单 SF Symbol] {text 截断到约 28 字,超出加 …}`。
- 无未完成项:只显示清单图标。

### `TodoPanel`(executable,View)
点开后的面板:

- 顶部:标题「待办」+ 剩余条数(`pending.count`)。
- 添加行:`TextField` 占位「添加待办…」;回车或点 `+` 提交;提交后清空输入框。
- 列表(`ScrollView` + `ForEach(items)`,按 `createdAt`):每行 = 勾选框(`toggle`) + 文字 + 删除 `×`。完成项**删除线 + 变灰、原位保留**。
- 底部:`开机自启` 开关 + `退出`。

### `LaunchAtLogin`(executable,helper)
封装 `SMAppService.mainApp`:`isEnabled` 读取状态,`register()/unregister()` 切换。面板底部开关绑定它。

### `TopBarTodoApp`(executable,`@main`)
- 持有 `@StateObject var store = TodoStore()`。
- `MenuBarExtra { TodoPanel() } label: { MenuBarLabel() }`,`.menuBarExtraStyle(.window)`,通过 environment 注入 store。

## 数据流

```
输入框提交 ──▶ store.add() ──▶ items 变更 ──▶ 写 UserDefaults
                                   └──▶ @Published 触发 ──▶ MenuBarLabel / TodoPanel 重渲染
Timer(4s) ──▶ store.advance() ──▶ displayIndex 变 ──▶ MenuBarLabel 重渲染
勾选框 ──▶ store.toggle() ──▶ 该项移出 pending ──▶ 顶栏不再轮播它
删除 × ──▶ store.delete()
```

## 边界处理

- `displayIndex` 始终对 `pending.count` 取模;列表变动导致越界时夹紧/归零。
- 无未完成项:Timer 空转,顶栏只显图标。
- 超长待办:顶栏截断显示,面板里看全文。
- 空 / 纯空白输入:`add` 直接忽略。
- 重启:从 UserDefaults 恢复 `items`;`displayIndex` 从 0 开始。
- 删除/完成当前正在显示的那条:下次 `advance`/重算时自然刷新。

## 测试

### 单元测试(`swift test`,打 `TopBarTodoCore`)
- `add`:空串/纯空白被忽略;正常文本追加且 `isDone=false`。
- `toggle`:翻转指定 id 的 `isDone`,不影响其他项。
- `delete`:按 id 移除,其他项保留。
- 持久化:`items` 写入后,新建 store 能从 UserDefaults 恢复出相同内容(测试用独立 `UserDefaults(suiteName:)` 注入,避免污染真实 defaults)。
- `pending`:只含未完成项,按 `createdAt` 排序。
- 轮播 `advance`:在 `pending` 上回绕;`pending` 为空时 `currentDisplay == nil` 且不崩。

### UI 验证(人工)
菜单栏 GUI 无法全自动点击。验证方式:`build.sh` 打包 → 启动 `.app` → 截图菜单栏确认图标出现、文字会轮播、点开面板能添加/勾选/删除。

## 项目结构

```
TopBarTodo/
  Package.swift
  build.sh
  Sources/
    TopBarTodoCore/
      TodoItem.swift
      TodoStore.swift
    TopBarTodo/
      TopBarTodoApp.swift
      MenuBarLabel.swift
      TodoPanel.swift
      LaunchAtLogin.swift
  Tests/
    TopBarTodoCoreTests/
      TodoStoreTests.swift
  docs/superpowers/specs/2026-05-31-topbar-todo-design.md
```

## 已确认决策

- 技术:原生 Swift / `MenuBarExtra`(window 样式)。
- 滚动:轮播切换,每 4 秒一条,仅未完成项。
- 完成:加删除线保留、可取消,顶栏不轮播。
- 位置:`~/Desktop/个人项目/TopBarTodo/`,独立 git 仓库。
- 开机自启:保留(`SMAppService`)。

## 迭代(2026-05-31):自适应间隔 + 上卷翻页

为做出"真翻页"动画,菜单栏从 SwiftUI `MenuBarExtra` 改为 **AppKit 自绘**。以上"技术/模块"中关于 `MenuBarExtra` / `MenuBarLabel` 的描述被本节取代;`TodoItem` / `TodoStore` / `TodoPanel` / `LaunchAtLogin` 不变。

- **轮播间隔自适应**:整轮 ~12 秒,每条 `clamp(12/未完成数, 2, 6)` 秒。逻辑放在 `TodoStore.carouselInterval`(纯函数,已单测)。
- **上卷翻页**:`StatusContentView`(自绘 `NSStatusItem` 内容)把"图标 + 文字"渲染成图作为图层内容,切换时用 `CATransition(.push, .fromBottom)` 做旧上滚出、新下滚入。
- **调度归位**:轮播定时器移出 `TodoStore`,改由 `StatusItemController` 持有——单次调度、每跳按当前 `carouselInterval` 重排;未完成 < 2 条时停表。**坑(已修)**:启动时数据已在 `TodoStore.init` 加载完,控制器订阅 `objectWillChange` 之后不会再收到变更,故必须在 `init` 末尾主动 `rescheduleIfNeeded()` 拉起定时器,否则轮播卡在第一条。
- **结构**:`@main` 用 `NSApplicationDelegateAdaptor` + 空 `Settings` 场景;`AppDelegate` 装配 `StatusItemController`;点击状态项用 `NSPopover(.transient)` 承载 `NSHostingController(TodoPanel)`。
- **已知环境限制**:带刘海的 Mac 上,菜单栏拥挤时最左侧(最新)的状态项会被刘海藏起来,带文字变宽更易触发。非程序 bug,⌘ 拖动图标或减少菜单栏小程序即可。

## 迭代(2026-05-31):改为悬浮窗(放弃菜单栏)

菜单栏在带刘海的机器上常被遮挡,改成**始终置顶的悬浮窗**。删除 `StatusItemController` / `StatusContentView`;`TodoItem` / `TodoStore` / `TodoPanel` / `LaunchAtLogin` 保留(轮播相关 API 仍在 `TodoStore`,当前形态未用)。

- **FloatingPanel**(`NSPanel` 子类):`[.borderless, .nonactivatingPanel]` + `level = .floating` + `collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]`,`canBecomeKey` 放开以便文字输入,`becomesKeyOnlyIfNeeded` 避免抢焦点,`isMovableByWindowBackground` 拖动整窗。
- **FloatingRootView**:`TodoPanel` 套 `.ultraThinMaterial` + 圆角;`.onHover` 驱动整体 `opacity`(0.6↔1.0)实现"移开变淡"。
- **尺寸坑(已修)**:① 用 `NSHostingView` 当 `contentView`(设 `contentViewController` 会把窗口缩到 `ScrollView` 近乎为 0 的 fitting size);② TodoPanel 列表改 `maxHeight: .infinity` 撑满;③ 只记忆位置、还原后强制回固定 320×420,并加"不在任何屏幕则重定位"兜底,避免历史坏 frame。
- 仍是 `.accessory`(无 Dock 图标),`@main` 用 `NSApplicationDelegateAdaptor` + 空 `Settings` 场景。
