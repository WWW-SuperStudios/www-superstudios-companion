// swift-tools-version: 6.0
import PackageDescription

let package = Package(
  name: "SuperStudiosCompanion",
  platforms: [.macOS(.v14)],
  products: [.executable(name: "SuperStudiosCompanion", targets: ["Companion"])],
  targets: [.executableTarget(name: "Companion")]
)
