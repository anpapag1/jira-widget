// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "JiraKit",
    platforms: [.macOS(.v15)],
    products: [.library(name: "JiraKit", targets: ["JiraKit"])],
    targets: [
        .target(name: "JiraKit"),
        .testTarget(name: "JiraKitTests", dependencies: ["JiraKit"]),
    ]
)
