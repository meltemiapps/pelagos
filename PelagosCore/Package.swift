// swift-tools-version: 6.0
// SPDX-License-Identifier: GPL-3.0-or-later
import PackageDescription

let package = Package(
    name: "PelagosCore",
    platforms: [.iOS(.v18), .watchOS(.v11), .macOS(.v15)],
    products: [.library(name: "PelagosCore", targets: ["PelagosCore"])],
    targets: [
        .target(name: "PelagosCore", resources: [.process("Resources")]),
        .testTarget(name: "PelagosCoreTests", dependencies: ["PelagosCore"])
    ])
