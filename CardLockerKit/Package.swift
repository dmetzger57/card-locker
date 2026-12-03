// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "CardLockerKit",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "CardLockerCore", targets: ["CardLockerCore"]),
    ],
    targets: [
        // Model, keyword rules, encryption and the encrypted file store: no UI code.
        .target(name: "CardLockerCore"),
        // `swift run Checks`: self-checks of the core that run on the Mac without Xcode.
        .executableTarget(name: "Checks", dependencies: ["CardLockerCore"]),
    ]
)
