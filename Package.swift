// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "TopBarTodo",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "TopBarTodoCore"),
        .executableTarget(
            name: "TopBarTodo",
            dependencies: ["TopBarTodoCore"]
        ),
        .testTarget(
            name: "TopBarTodoCoreTests",
            dependencies: ["TopBarTodoCore"]
        ),
    ]
)
