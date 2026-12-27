// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "InterfusionCompanion",
    platforms: [.macOS(.v14)],
    products: [.executable(name: "InterfusionCompanion", targets: ["Companion"])],
    targets: [.executableTarget(name: "Companion")]
)
