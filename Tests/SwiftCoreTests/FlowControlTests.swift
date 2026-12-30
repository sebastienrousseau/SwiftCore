// SPDX-FileCopyrightText: 2026 Sebastien Rousseau
// SPDX-License-Identifier: Apache-2.0 OR MIT

import Foundation
import XCTest

@testable import SwiftCore

private final class TestClock: UTCClock, @unchecked Sendable {
  var current: Date
  init(_ seconds: TimeInterval = 0) { self.current = Date(timeIntervalSince1970: seconds) }
  func now() -> Date { current }
  func advance(by seconds: TimeInterval) { current = current.addingTimeInterval(seconds) }
}

final class FlowControlTests: XCTestCase {
  func testTokenBucketConsumeRefillWaitAndReset() {
    let clock = TestClock(100)
    var bucket = TokenBucket(capacity: 4, refillRatePerSecond: 2, clock: clock)

    XCTAssertTrue(bucket.tryConsume(0))
    XCTAssertEqual(bucket.waitTime(for: 0), 0)
    XCTAssertEqual(bucket.availableTokens(), 4)
    XCTAssertTrue(bucket.tryConsume(3))
    XCTAssertEqual(bucket.availableTokens(), 1)
    XCTAssertEqual(bucket.waitTime(for: 1), 0)
    XCTAssertFalse(bucket.tryConsume(2))
    XCTAssertEqual(bucket.waitTime(for: 2), 0.5, accuracy: 1e-9)

    clock.advance(by: 1.0)
    XCTAssertEqual(bucket.availableTokens(), 3)
    XCTAssertTrue(bucket.tryConsume(2))

    bucket.reset()
    XCTAssertEqual(bucket.availableTokens(), 4)
  }

  func testBackoffScheduleNoneFullEqualAndExhaustion() {
    var none = BackoffSchedule(
      baseDelay: 1, multiplier: 2, maxDelay: 5, maxAttempts: 4, jitter: .none)
    XCTAssertNil(none.delay(forAttempt: -1))
    XCTAssertEqual(none.delay(forAttempt: 0), 1)
    XCTAssertEqual(none.delay(forAttempt: 1), 2)
    XCTAssertEqual(none.delay(forAttempt: 2), 4)
    XCTAssertEqual(none.delay(forAttempt: 3), 5)
    XCTAssertNil(none.delay(forAttempt: 4))

    var full = BackoffSchedule(baseDelay: 1, maxDelay: 4, maxAttempts: 3, jitter: .full, seed: 42)
    let f0 = full.delay(forAttempt: 0)!
    XCTAssertTrue(0 <= f0 && f0 <= 1)

    var equal = BackoffSchedule(
      baseDelay: 2, maxDelay: 10, maxAttempts: 3, jitter: .equal, seed: 42)
    let e0 = equal.delay(forAttempt: 0)!
    XCTAssertTrue(1 <= e0 && e0 <= 2)
  }

  func testThrottleGateAndDebounceWindow() {
    let clock = TestClock(10)
    var gate = ThrottleGate(interval: 2.0, clock: clock)
    XCTAssertTrue(gate.shouldAllow())
    XCTAssertFalse(gate.shouldAllow())
    clock.advance(by: 1.9)
    XCTAssertFalse(gate.shouldAllow())
    clock.advance(by: 0.2)
    XCTAssertTrue(gate.shouldAllow())
    gate.reset()
    XCTAssertTrue(gate.shouldAllow())

    var debounce = DebounceWindow(quietPeriod: 1.5, clock: clock)
    XCTAssertFalse(debounce.isPending)
    XCTAssertFalse(debounce.pollReady())
    debounce.trigger()
    XCTAssertTrue(debounce.isPending)
    clock.advance(by: 1.0)
    XCTAssertFalse(debounce.pollReady())
    debounce.trigger()
    clock.advance(by: 1.6)
    XCTAssertTrue(debounce.pollReady())
    XCTAssertFalse(debounce.isPending)
    debounce.trigger()
    debounce.reset()
    XCTAssertFalse(debounce.isPending)
  }
}
