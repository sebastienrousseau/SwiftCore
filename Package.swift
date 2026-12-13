// swift-tools-version: 6.2
// SPDX-FileCopyrightText: 2026 Sebastien Rousseau
// SPDX-License-Identifier: Apache-2.0 OR MIT

import PackageDescription

let package = Package(
  name: "SwiftCore",
  platforms: [
    .iOS(.v17),
    .macOS(.v14),
    .tvOS(.v17),
    .watchOS(.v10),
  ],
  products: [
    .library(name: "SwiftCore", targets: ["SwiftCore"]),
  ],
  targets: [
    .target(name: "SwiftCore"),
    .testTarget(name: "SwiftCoreTests", dependencies: ["SwiftCore"]),
  ]
)
