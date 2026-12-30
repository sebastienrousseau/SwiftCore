// SPDX-FileCopyrightText: 2026 Sebastien Rousseau
// SPDX-License-Identifier: Apache-2.0 OR MIT

import Foundation
import XCTest

@testable import SwiftCore

private final class MutableClock: UTCClock, @unchecked Sendable {
  var current: Date
  init(_ date: Date) { self.current = date }
  func now() -> Date { current }
}

final class AdvancedPrimitivesTests: XCTestCase {
  // MARK: - LRUCache

  func testLRUCacheEvictionCostTTLAndTelemetry() {
    let clock = MutableClock(Date(timeIntervalSince1970: 1_000))
    var cache = LRUCache<String, Int>(maxEntries: 3, maxCost: 10, clock: clock)

    XCTAssertTrue(cache.isEmpty)
    XCTAssertEqual(cache.stats.hitRate, 0)
    XCTAssertNil(cache.value(forKey: "missing"))
    XCTAssertEqual(cache.stats.misses, 1)

    cache.setValue(1, forKey: "a", cost: 4)
    cache.setValue(2, forKey: "b", cost: 4, ttl: 5)
    XCTAssertEqual(cache.count, 2)
    XCTAssertEqual(cache.totalCost, 8)

    // Promote "a" to MRU
    XCTAssertEqual(cache.value(forKey: "a"), 1)
    XCTAssertEqual(cache.stats.hits, 1)
    XCTAssertGreaterThan(cache.stats.hitRate, 0)

    // Updating existing key replaces cost and keeps position
    cache.setValue(10, forKey: "a", cost: 2)
    XCTAssertEqual(cache.totalCost, 6)

    // Adding "c" fits; promote middle node "a" to MRU, then add "d" to evict LRU ("b")
    cache.setValue(3, forKey: "c", cost: 2)
    XCTAssertEqual(cache.value(forKey: "a"), 10)
    cache.setValue(4, forKey: "d", cost: 2)
    XCTAssertNil(cache.value(forKey: "b"))
    XCTAssertEqual(cache.stats.evictions, 1)

    // Free-list reuse + removeValue
    XCTAssertEqual(cache.removeValue(forKey: "c"), 3)
    XCTAssertNil(cache.removeValue(forKey: "nonexistent"))
    cache.setValue(5, forKey: "e", cost: 1, ttl: 2)
    cache.setValue(6, forKey: "f", cost: 1, ttl: 10)

    // Advance clock past "e" TTL
    clock.current = Date(timeIntervalSince1970: 1_003)
    XCTAssertNil(cache.value(forKey: "e"))
    XCTAssertEqual(cache.stats.expirations, 1)

    // Purge remaining expired entries
    clock.current = Date(timeIntervalSince1970: 1_020)
    XCTAssertEqual(cache.purgeExpired(), 1)

    // Cost-based eviction & removeAll
    cache.setValue(99, forKey: "heavy", cost: 9)
    XCTAssertEqual(cache.value(forKey: "heavy"), 99)
    cache.removeAll()
    XCTAssertTrue(cache.isEmpty)
    XCTAssertEqual(cache.totalCost, 0)

    var stats = cache.stats
    stats.reset()
    XCTAssertEqual(stats.hits, 0)
  }

  // MARK: - SignalFilter

  func testLowPassHighPassAndOneEuroFilters() {
    var lp = LowPassFilter(cutoffFrequency: 5.0, deltaTime: 1.0 / 60.0)
    let clampedLP = LowPassFilter(alpha: 1.5)
    XCTAssertEqual(clampedLP.alpha, 1.0)
    XCTAssertEqual(lp.process(.nan), 0)
    XCTAssertEqual(lp.process(10.0), 10.0)
    let smoothed = lp.process(20.0)
    XCTAssertGreaterThan(smoothed, 10.0)
    XCTAssertLessThan(smoothed, 20.0)
    lp.reset()
    XCTAssertNil(lp.value)

    var hp = HighPassFilter(alpha: 0.8)
    XCTAssertEqual(hp.process(.infinity), 0)
    XCTAssertEqual(hp.process(10.0), 0)
    XCTAssertGreaterThan(hp.process(15.0), 0)
    hp.reset()
    XCTAssertEqual(hp.value, 0)

    var euro = OneEuroFilter(minCutoff: 1.0, beta: 0.05)
    XCTAssertEqual(euro.process(.nan, deltaTime: 1.0 / 60.0), 0)
    XCTAssertEqual(euro.process(0.0, deltaTime: 1.0 / 60.0), 0.0)
    let slow = euro.process(0.1, deltaTime: 1.0 / 60.0)
    let fast = euro.process(100.0, deltaTime: 1.0 / 60.0)
    XCTAssertGreaterThan(fast, slow)
    euro.reset()
    XCTAssertEqual(euro.process(5.0, deltaTime: 1.0 / 60.0), 5.0)
    XCTAssertEqual(lp, lp)
    XCTAssertEqual(hp, hp)
    XCTAssertEqual(euro, euro)
  }

  // MARK: - RingBuffer

  func testRingBufferPushPopOverwriteAndMean() {
    var buffer = RingBuffer<Double>(capacity: 3)
    XCTAssertTrue(buffer.isEmpty)
    XCTAssertNil(buffer.latest)
    XCTAssertNil(buffer.popFirst())
    XCTAssertEqual(buffer.mean(), 0)

    buffer.push(10)
    buffer.push(20)
    buffer.push(30)
    XCTAssertTrue(buffer.isFull)
    XCTAssertEqual(buffer.latest, 30)
    XCTAssertEqual(buffer.snapshot(), [10, 20, 30])
    XCTAssertEqual(buffer.mean(), 20)

    // Overwrite oldest
    buffer.push(40)
    XCTAssertEqual(buffer.snapshot(), [20, 30, 40])
    XCTAssertEqual(buffer.popFirst(), 20)
    XCTAssertEqual(buffer.count, 2)

    buffer.removeAll()
    XCTAssertTrue(buffer.isEmpty)
  }
}
