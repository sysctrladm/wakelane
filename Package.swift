// swift-tools-version: 5.9
import PackageDescription

var products: [Product] = [.library(name: "WakelaneCore", targets: ["WakelaneCore"])]
var targets: [Target] = [
    .target(name: "WakelaneCore"),
    .testTarget(name: "WakelaneCoreTests", dependencies: ["WakelaneCore"])
]
#if os(macOS)
products.append(.executable(name: "Wakelane", targets: ["Wakelane"]))
products.append(.executable(name: "WakelaneHelper", targets: ["WakelaneHelper"]))
targets.append(.target(name: "WakelaneMac", dependencies: ["WakelaneCore"], linkerSettings: [.linkedFramework("IOKit"), .linkedFramework("Security")]))
targets.append(.executableTarget(name: "WakelaneHelper", dependencies: ["WakelaneCore", "WakelaneMac"]))
targets.append(.executableTarget(name: "Wakelane", dependencies: ["WakelaneCore", "WakelaneMac"], linkerSettings: [
    .linkedFramework("AppKit"), .linkedFramework("IOKit"), .linkedFramework("ServiceManagement")
]))
#endif
let package = Package(name: "Wakelane", platforms: [.macOS(.v13)], products: products, targets: targets)
