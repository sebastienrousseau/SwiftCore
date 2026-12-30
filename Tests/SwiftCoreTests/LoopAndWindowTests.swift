// SPDX-FileCopyrightText: 2026 Sebastien Rousseau
// SPDX-License-Identifier: Apache-2.0 OR MIT

import Foundation
import XCTest

@testable import SwiftCore

private final class StepClock: UTCClock, @unchecked Sendable {
  var current: Date
  init(_ seconds: TimeInterval) { self.current = Date(timeIntervalSince1970: seconds) }
  func now() -> Date { current }
}

final class LoopAndWindowTests: XCTestCase {
  func testFixedTimestepLoopClampsAccumulatesAndResets() {
    var loop = FixedTimestepLoop(fixedDelta: 0.25, maxFrameDelta: 1.0)
    XCTAssertEqual(loop.interpolationAlpha, 0)
    XCTAssertEqual(loop.advance(by: -0.1), 0)
    XCTAssertEqual(loop.advance(by: .nan), 0)

    XCTAssertEqual(loop.advance(by: 0.1), 0)
    XCTAssertEqual(loop.interpolationAlpha, 0.4, accuracy: 1e-9)

    XCTAssertEqual(loop.advance(by: 0.5), 2)
    XCTAssertEqual(loop.totalSteps, 2)
    XCTAssertEqual(loop.totalSimulatedTime, 0.5, accuracy: 1e-9)
    XCTAssertEqual(loop.accumulator, 0.1, accuracy: 1e-9)

    // Spiral-of-death clamp to maxFrameDelta (1.0s)
    XCTAssertEqual(loop.advance(by: 5.0), 4)
    XCTAssertEqual(loop.totalSteps, 6)

    loop.reset()
    XCTAssertEqual(loop.totalSteps, 0)
    XCTAssertEqual(loop.totalSimulatedTime, 0)
    XCTAssertEqual(loop.accumulator, 0)
  }

  func testSlidingWindowCounterExpiresAndCompacts() {
    let clock = StepClock(100)
    var counter = SlidingWindowCounter(windowDuration: 10, clock: clock)
    XCTAssertEqual(counter.count(), 0)

    counter.record()
    clock.current = Date(timeIntervalSince1970: 105)
    counter.record()
    XCTAssertEqual(counter.count(), 2)

    clock.current = Date(timeIntervalSince1970: 110)
    XCTAssertEqual(counter.count(), 1)

    clock.current = Date(timeIntervalSince1970: 120)
    XCTAssertEqual(counter.count(), 0)

    counter.record()
    counter.reset()
    XCTAssertEqual(counter.count(), 0)
  }
}
