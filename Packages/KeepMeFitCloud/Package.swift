// swift-tools-version: 6.0
import PackageDescription

// Everything that talks to the KeepMeFit server, kept out of the core so the
// core stays free of network dependencies.
let package = Package(
    name: "KeepMeFitCloud",
    platforms: [.iOS(.v18), .macOS(.v14)],
    products: [
        .library(name: "KeepMeFitCloud", targets: ["KeepMeFitCloud"])
    ],
    dependencies: [
        .package(path: "../KeepMeFitCore"),
        .package(url: "https://github.com/supabase/supabase-swift.git", from: "2.55.0")
    ],
    targets: [
        .target(name: "KeepMeFitCloud", dependencies: [
            .product(name: "KeepMeFitCore", package: "KeepMeFitCore"),
            .product(name: "Supabase", package: "supabase-swift")
        ])
    ]
)
