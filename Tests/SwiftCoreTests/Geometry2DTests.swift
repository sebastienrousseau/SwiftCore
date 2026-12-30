// SPDX-FileCopyrightText: 2026 Sebastien Rousseau
// SPDX-License-Identifier: Apache-2.0 OR MIT

import XCTest
@testable import SwiftCore

final class Geometry2DTests: XCTestCase {
  func testClampLerpAndSmoothstep() {
    XCTAssertEqual(Geometry2D.clamp(15, min: 0, max: 10), 10)
    XCTAssertEqual(Geometry2D.clamp(-2, min: 0, max: 10), 0)
    XCTAssertEqual(Geometry2D.lerp(from: 10, to: 20, t: 0.25), 12.5, accuracy: 1e-9)
    XCTAssertEqual(Geometry2D.lerp(from: 10, to: 20, t: 2.0), 20.0, accuracy: 1e-9)
    XCTAssertEqual(Geometry2D.smoothstep(edge0: 0, edge1: 10, x: 5), 0.5, accuracy: 1e-9)
    XCTAssertEqual(Geometry2D.smoothstep(edge0: 0, edge1: 10, x: -1), 0.0, accuracy: 1e-9)
  }

  func testAspectFitRectCentersContent() {
    let fitted = Geometry2D.aspectFitRect(
      contentWidth: 200,
      contentHeight: 100,
      inX: 10,
      y: 20,
      width: 100,
      height: 100
    )
    XCTAssertEqual(fitted.x, 10, accuracy: 1e-9)
    XCTAssertEqual(fitted.y, 45, accuracy: 1e-9)
    XCTAssertEqual(fitted.width, 100, accuracy: 1e-9)
    XCTAssertEqual(fitted.height, 50, accuracy: 1e-9)
  }

  func testSegmentCircleIntersection() {
    XCTAssertTrue(
      Geometry2D.segmentIntersectsCircle(ax: 0, ay: 0, bx: 10, by: 0, cx: 5, cy: 2, radius: 2.5)
    )
    XCTAssertFalse(
      Geometry2D.segmentIntersectsCircle(ax: 0, ay: 0, bx: 10, by: 0, cx: 5, cy: 3, radius: 2.5)
    )
    XCTAssertTrue(
      Geometry2D.segmentIntersectsCircle(ax: 1, ay: 1, bx: 1, by: 1, cx: 2, cy: 1, radius: 1.0)
    )
  }
}
