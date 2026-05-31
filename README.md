# TopBar Todo

一个始终**浮在所有 app 之上**的待办备忘录(macOS)。切到任何应用,它都飘在最上层。

> 名字 `TopBarTodo` 是早期版本(菜单栏)留下的,现已改为悬浮窗形态;内部标识沿用未改名。

- **悬浮置顶**:无边框面板,始终浮在最前,跨所有 Space,可浮在全屏 app 之上。
- **完整列表常驻**:标题 + 输入框 + 待办列表(勾选完成 / 删除),随时能看能加。
- **毛玻璃 + 移开变淡**:半透明材质;鼠标移开时整体变淡降低存在感,移上去恢复清晰。
- **可拖动 + 记忆位置/大小**:拖背景移动、拖边缘缩放,重启回到原处。
- **可折叠**:点标题左侧箭头折叠成一条标题栏,再点展开(展开高度会被记住)。
- **非激活**:点它不会抢走你当前 app 的焦点,但点输入框能正常打字。
- 完成项**加删除线保留**(可取消)。数据存本地 UserDefaults,重启不丢。
- 可在面板底部开启「开机自启」。

## 构建运行

```sh
./build.sh            # 编译并打包成 TopBarTodo.app(ad-hoc 签名、隐藏 Dock 图标)
open TopBarTodo.app   # 启动
```

需要 Xcode 命令行工具(Swift 5.9+)。退出:点面板右下角「退出」。

## 开发

```sh
swift test            # 跑核心逻辑单测(TopBarTodoCore)
swift build           # 仅编译
```

## 结构

```
Sources/
  TopBarTodoCore/     # 纯逻辑,无 UI:TodoItem、TodoStore(增删改 + 持久化)
  TopBarTodo/         # App(@main + AppDelegate)
                      #   FloatingPanel       NSPanel:置顶/跨 Space/非激活/记忆位置
                      #   FloatingRootView    毛玻璃 + 圆角 + 移开变淡 的外壳
                      #   TodoPanel           SwiftUI 待办面板(标题/添加/列表/底栏)
                      #   LaunchAtLogin       SMAppService 开机自启
Tests/TopBarTodoCoreTests/   # TodoStore 单测
docs/superpowers/specs/      # 设计文档
build.sh              # 打包脚本
```
