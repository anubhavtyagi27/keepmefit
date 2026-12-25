// swift-tools-version: 6.0
import PackageDescription

// Platform-independent logic for KeepMeFit. Keeping it free of SwiftUI and
// SwiftData means it can be tested with `swift test` on macOS or Linux.
let package = Package(
    name: "KeepMeFitCore",
    platforms: [.iOS(.v18), .macOS(.v14)],
    products: [
        .library(name: "KeepMeFitCore", targets: ["KeepMeFitCore"])
    ],
    dependencies: [
        .package(url: "https://github.com/weichsel/ZIPFoundation.git", from: "0.9.19")
    ],
    targets: [
        .target(name: "KeepMeFitCore", dependencies: ["ZIPFoundation"]),
        .testTarget(name: "KeepMeFitCoreTests", dependencies: ["KeepMeFitCore", "ZIPFoundation"])
    ]
)
