// swift-tools-version: 6.2
import PackageDescription
let package = Package(name: "Stutter", platforms: [.macOS(.v15)],
    dependencies: [.package(path: "build/ant")],
    targets: [
        .target(name: "Acoustic", dependencies: [.product(name: "Uhm", package: "ant")], path: "Audio"),
        .executableTarget(name: "Stutter", dependencies: ["Acoustic"], path: "Sources"),
        .executableTarget(name: "Probe", dependencies: ["Acoustic", .product(name: "Uhm", package: "ant")], path: "Probe")
    ], swiftLanguageModes: [.v5])
