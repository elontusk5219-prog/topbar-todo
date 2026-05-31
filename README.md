# TopBar Todo

常驻 macOS 菜单栏(顶栏)的待办备忘录。

- 顶栏**自动轮播**显示未完成待办,切换时是**上卷翻页**动画(旧的上滚出、新的下滚入)。
- **间隔随条数自适应**:整轮约 12 秒,每条 `clamp(12/条数, 2, 6)` 秒——条多看得快、条少不催。
- 点击图标**展开面板**:加待办、勾选完成、删除。
- 完成项**加删除线保留**(可取消),顶栏不再轮播它。
- 数据存在本地 UserDefaults,重启不丢。
- 可在面板底部开启「开机自启」。

## 构建运行

```sh
./build.sh            # 编译并打包成 TopBarTodo.app(ad-hoc 签名、隐藏 Dock 图标)
open TopBarTodo.app   # 启动
```

需要 Xcode 命令行工具(Swift 5.9+)。打出来的 `.app` 可拖进「系统设置 → 登录项」,或直接用面板里的开机自启开关。

## 开发

```sh
swift test            # 跑核心逻辑单测(TopBarTodoCore)
swift build           # 仅编译
```

## 结构

```
Sources/
  TopBarTodoCore/     # 纯逻辑,无 UI:TodoItem、TodoStore(增删改 + 持久化 + 轮播下标 + 自适应间隔)
  TopBarTodo/         # App(@main + AppDelegate)
                      #   StatusItemController  AppKit 菜单栏:NSStatusItem + NSPopover + 轮播调度
                      #   StatusContentView     状态项自绘 + CATransition 上卷翻页
                      #   TodoPanel             SwiftUI 展开面板(由 NSPopover 承载)
                      #   LaunchAtLogin         SMAppService 开机自启
Tests/TopBarTodoCoreTests/   # TodoStore 单测(含自适应间隔)
docs/superpowers/specs/      # 设计文档
build.sh              # 打包脚本
```

## 已知环境限制:刘海(notch)

在带刘海的 MacBook 上,如果菜单栏图标很多,新加的状态项(尤其带文字变宽后)可能被刘海挡住、看不见。这不是程序 bug,是 macOS 在空间不够时会把靠近刘海的状态项藏起来。解决:

- **按住 ⌘ 拖动**菜单栏图标,把它从刘海后面挪到右边显眼处;或
- 退掉一两个不常用的菜单栏小程序腾出空间;或
- 把 `MenuBarLabel.swift` 里的 `maxChars` 调小,让文字更短更容易塞下。
