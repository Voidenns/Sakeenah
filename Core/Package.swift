// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "SakeenahCore",
    platforms: [.iOS(.v17), .macOS(.v13)],
    products: [.library(name: "SakeenahCore", targets: ["SakeenahCore"])],
    dependencies: [.package(url: "https://github.com/batoulapps/adhan-swift.git", exact: "1.5.0")],
    targets: [
        .target(name: "SakeenahCore", dependencies: [.product(name: "Adhan", package: "adhan-swift")], resources: [.process("Resources")]),
        .testTarget(name: "SakeenahCoreTests", dependencies: ["SakeenahCore"])
    ],
    swiftLanguageModes: [.v5]
)
