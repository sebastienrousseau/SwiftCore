// SPDX-FileCopyrightText: 2026 Sebastien Rousseau
// SPDX-License-Identifier: Apache-2.0 OR MIT

import Foundation
import XCTest

@testable import SwiftCore

final class SwiftCoreTests: XCTestCase {
  // MARK: - UTCDay, Clocks & DailyStreak

  func testUTCDayCivilRoundTripAndLeapYears() {
    let epoch = UTCDay(date: Date(timeIntervalSince1970: 0))
    XCTAssertEqual(epoch.rawValue, 0)
    XCTAssertEqual(epoch.gregorianOrdinal, 719_163)
    XCTAssertEqual(epoch.yyyymmdd, 19_700_101)
    XCTAssertEqual(epoch.civilDate.year, 1970)
    XCTAssertEqual(epoch.civilDate.month, 1)
    XCTAssertEqual(epoch.civilDate.day, 1)

    XCTAssertEqual(UTCDay(year: 2000, month: 2, day: 29)?.yyyymmdd, 20_000_229)
    XCTAssertNil(UTCDay(year: 2100, month: 2, day: 29))
    XCTAssertNil(UTCDay(year: 2024, month: 13, day: 1))
    XCTAssertNil(UTCDay(year: 2024, month: 4, day: 31))
    XCTAssertEqual(UTCDay(year: 2026, month: 12, day: 13)?.yyyymmdd, 20_261_213)
    XCTAssertEqual(UTCDay(year: 1969, month: 12, day: 31)?.rawValue, -1)

    let day = UTCDay(year: 2024, month: 2, day: 29)!
    XCTAssertEqual(UTCDay(date: day.startOfDay), day)
    XCTAssertEqual(UTCDay(date: day.endOfDay), day)
    XCTAssertTrue(day.advanced(by: 1).isConsecutive(after: day))
    XCTAssertEqual(day.distance(to: day.advanced(by: 5)), 5)
    XCTAssertTrue(day < day.advanced(by: 1))
    XCTAssertEqual(UTCDay.daysInMonth(2, year: 2024), 29)
    XCTAssertEqual(UTCDay.daysInMonth(2, year: 2023), 28)
    XCTAssertEqual(UTCDay.daysInMonth(11, year: 2023), 30)
    XCTAssertEqual(UTCDay.daysInMonth(12, year: 2023), 31)
    XCTAssertEqual(UTCDay.daysInMonth(0, year: 2023), 0)
  }

  func testUTCDaySeedsAndClocks() {
    let day = UTCDay(rawValue: 20_000)
    let next = day.advanced(by: 1)
    XCTAssertEqual(day.seed(), day.seed())
    XCTAssertNotEqual(day.seed(), next.seed())
    XCTAssertNotEqual(day.seed(salt: 1), day.seed(salt: 2))

    let fixed = FixedUTCClock(date: day.startOfDay)
    XCTAssertEqual(fixed.today, day)
    let system = SystemUTCClock()
    XCTAssertGreaterThan(system.today.rawValue, 0)
  }

  func testDailyStreakIdempotencyGapAndLongest() {
    var streak = DailyStreak(currentStreak: -5, longestStreak: -1, bestScore: -10)
    XCTAssertEqual(streak.currentStreak, 0)
    XCTAssertEqual(streak.longestStreak, 0)
    XCTAssertEqual(streak.bestScore, 0)

    let d1 = UTCDay(rawValue: 100)
    XCTAssertTrue(streak.record(day: d1, score: 50))
    XCTAssertFalse(streak.record(day: d1, score: 90))
    XCTAssertEqual(streak.bestScore, 90)
    XCTAssertEqual(streak.currentStreak, 1)
    XCTAssertFalse(streak.record(day: d1.advanced(by: -1), score: 10))
    XCTAssertTrue(streak.record(day: d1.advanced(by: 1), score: 120))
    XCTAssertEqual(streak.currentStreak, 2)
    XCTAssertEqual(streak.longestStreak, 2)
    XCTAssertTrue(streak.record(day: d1.advanced(by: 5), score: 30))
    XCTAssertEqual(streak.currentStreak, 1)
    XCTAssertEqual(streak.longestStreak, 2)
  }

  // MARK: - SeededRandomNumberGenerator

  func testPRNGForkDeterminismAndDistributions() throws {
    var rng = SeededRandomNumberGenerator(seed: 0xDEAD_BEEF)
    let childA = rng.fork(domain: 1)
    let childB = rng.fork(domain: 2)
    XCTAssertNotEqual(childA.state, childB.state)

    var copy = rng
    for _ in 0..<20 {
      XCTAssertEqual(rng.next(), copy.next())
    }

    let encoded = try JSONEncoder().encode(rng)
    let decoded = try JSONDecoder().decode(SeededRandomNumberGenerator.self, from: encoded)
    XCTAssertEqual(rng, decoded)

    XCTAssertFalse(rng.nextBool(probability: -1))
    XCTAssertTrue(rng.nextBool(probability: 2))
    _ = rng.nextBool(probability: 0.5)

    for _ in 0..<100 {
      let value = rng.nextInt(in: -5...5)
      XCTAssertTrue((-5...5).contains(value))
      let sample = rng.nextGaussian()
      XCTAssertTrue(sample.isFinite)
    }

    // Full Int range branch
    _ = rng.nextInt(in: Int.min...Int.max)
    // Trigger unbiased rejection-sampling retry across many draws on a non-power-of-2 span
    var biasRng = SeededRandomNumberGenerator(seed: 1)
    for _ in 0..<10_000 {
      let val = biasRng.nextInt(in: 0...((Int.max / 2) + 123))
      XCTAssertGreaterThanOrEqual(val, 0)
    }

    XCTAssertNil(rng.pick(from: [Int]()))
    let colors = ["red", "green", "blue"]
    let picked = rng.pick(from: colors)
    XCTAssertNotNil(picked)
    XCTAssertTrue(colors.contains(picked!))
  }

  // MARK: - StateDigest

  func testStateDigestCanonicalizationAndCollisionResistance() {
    var d1 = StateDigest()
    d1.append("ab")
    d1.append("c")

    var d2 = StateDigest()
    d2.append("a")
    d2.append("bc")
    XCTAssertNotEqual(d1.value, d2.value)

    var negZero = StateDigest()
    negZero.append(quantized: -0.0)
    var posZero = StateDigest()
    posZero.append(quantized: 0.0)
    XCTAssertEqual(negZero.value, posZero.value)

    var nan = StateDigest()
    nan.append(quantized: .nan)
    var posInf = StateDigest()
    posInf.append(quantized: .infinity)
    var negInf = StateDigest()
    negInf.append(quantized: -.infinity)
    XCTAssertEqual(Set([nan.value, posInf.value, negInf.value]).count, 3)

    var misc = StateDigest()
    misc.append(-42)
    misc.append(true)
    misc.append(false)
    misc.append(bytes: [1, 2, 3])
    XCTAssertEqual(misc.hexString.count, 16)
    XCTAssertEqual(StateDigest.hash(bytes: [1, 2, 3]), StateDigest.hash(bytes: [1, 2, 3]))
  }

  // MARK: - ShuffledBag

  func testShuffledBagAntiRepeatAndSnapshot() {
    var empty = ShuffledBag<Int>(items: [], seed: 1)
    XCTAssertTrue(empty.isEmpty)
    XCTAssertNil(empty.peek())
    XCTAssertNil(empty.next())

    let items = [1, 2, 3, 4]
    var bag = ShuffledBag(items: items, seed: 42)
    let firstPeek = bag.peek()
    XCTAssertEqual(bag.next(), firstPeek)
    XCTAssertEqual(bag.remainingCount, 3)

    let snap = bag.snapshot()
    var restored = ShuffledBag(items: items, seed: 999)
    XCTAssertTrue(restored.restore(from: snap))
    XCTAssertEqual(restored.remainingCount, 3)
    XCTAssertFalse(
      restored.restore(from: .init(remainingIndices: [99], lastIndex: nil, rngState: 0)))
    XCTAssertFalse(restored.restore(from: .init(remainingIndices: [0], lastIndex: 99, rngState: 0)))

    var previous = bag.next()!
    for _ in 0..<40 {
      let current = bag.next()!
      XCTAssertNotEqual(current, previous)
      previous = current
    }

    bag.reset(seed: 7)
    XCTAssertEqual(bag.remainingCount, 0)
  }

  // MARK: - VersionedEnvelope

  func testVersionedEnvelopeMigrationsAndIntegrity() throws {
    struct V1: Codable { let name: String }
    struct V2: Codable, Equatable {
      let name: String
      let count: Int
    }

    XCTAssertThrowsError(try VersionedEnvelope(schemaVersion: 0, payload: V1(name: "a")))

    let v1Env = try VersionedEnvelope(schemaVersion: 1, payload: V1(name: "alpha"))
    let v1Data = try v1Env.encoded()

    let migration = SchemaMigration(fromVersion: 1) { data in
      let old = try JSONDecoder().decode(V1.self, from: data)
      return try JSONEncoder().encode(V2(name: old.name, count: 1))
    }

    let migrated = try VersionedEnvelope.decode(
      V2.self,
      from: v1Data,
      currentVersion: 2,
      migrations: [migration]
    )
    XCTAssertEqual(migrated, V2(name: "alpha", count: 1))

    // Missing migration
    XCTAssertThrowsError(try VersionedEnvelope.decode(V2.self, from: v1Data, currentVersion: 2))

    // Future version
    let v3Env = try VersionedEnvelope(schemaVersion: 3, payload: V2(name: "beta", count: 2))
    let v3Data = try v3Env.encoded()
    XCTAssertThrowsError(try VersionedEnvelope.decode(V2.self, from: v3Data, currentVersion: 2))

    // Corrupt checksum by flipping one byte inside serialized JSON payloadData
    var jsonObject = try XCTUnwrap(
      JSONSerialization.jsonObject(with: v1Data) as? [String: Any]
    )
    jsonObject["checksum"] = 0
    let tamperedData = try JSONSerialization.data(withJSONObject: jsonObject)
    XCTAssertThrowsError(
      try VersionedEnvelope.decode(V1.self, from: tamperedData, currentVersion: 1))

    // Invalid currentVersion
    XCTAssertThrowsError(try VersionedEnvelope.decode(V1.self, from: v1Data, currentVersion: 0))

    // Stored schemaVersion < 1
    let zeroVerJSON = try JSONSerialization.data(
      withJSONObject: [
        "schemaVersion": 0,
        "checksum": 0,
        "payloadData": Data("{}".utf8).base64EncodedString(),
      ]
    )
    XCTAssertThrowsError(
      try VersionedEnvelope.decode(V1.self, from: zeroVerJSON, currentVersion: 1))

    // Valid envelope & checksum, but incompatible payload type
    let wrongTypeData = try v1Env.encoded()
    struct Unrelated: Codable { let requiredFlag: Bool }
    XCTAssertThrowsError(
      try VersionedEnvelope.decode(Unrelated.self, from: wrongTypeData, currentVersion: 1)
    )

    // Corrupt JSON
    XCTAssertThrowsError(
      try VersionedEnvelope.decode(V1.self, from: Data("bad".utf8), currentVersion: 1))
  }
}
