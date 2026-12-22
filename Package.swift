// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "SideloadExpiry",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "SideloadCore"),
        .executableTarget(name: "SideloadExpiry", dependencies: ["SideloadCore"]),
        .testTarget(name: "SideloadCoreTests", dependencies: ["SideloadCore"]),
    ]
)
