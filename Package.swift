// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "RexDock",
    platforms: [.macOS(.v14)],
    products: [.executable(name: "RexDock", targets: ["RexDock"])],
    targets: [.executableTarget(name: "RexDock"), .testTarget(name: "RexDockTests", dependencies: ["RexDock"])]
)
