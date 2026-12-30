// SPDX-FileCopyrightText: 2026 Sebastien Rousseau
// SPDX-License-Identifier: Apache-2.0 OR MIT

import Foundation

/// A proleptic Gregorian UTC calendar day represented as whole days since 1970-01-01.
///
/// Uses Howard Hinnant's branch-free integer civil-date algorithms so calendar
/// conversions require zero `Calendar` allocations and produce identical results
/// across Apple platforms, Linux, and WebAssembly.
public struct UTCDay: RawRepresentable, Comparable, Hashable, Codable, Sendable, Strideable {
  /// Whole seconds in a nominal UTC day (86,400).
  public static let secondsPerDay: TimeInterval = 86_400

  /// Proleptic Gregorian ordinal of 1970-01-01 (`date(1970, 1, 1).toordinal()`).
  public static let unixEpochOrdinal = 719_163

  /// Whole UTC days since 1970-01-01 (negative for pre-epoch dates).
  public let rawValue: Int

  public init(rawValue: Int) {
    self.rawValue = rawValue
  }

  /// Creates the UTC day containing `date`.
  public init(date: Date) {
    self.rawValue = Int(floor(date.timeIntervalSince1970 / Self.secondsPerDay))
  }

  /// Creates a UTC day from a proleptic Gregorian civil date.
  /// Returns `nil` if `month` is outside `1...12` or `day` is invalid for that month/year.
  public init?(year: Int, month: Int, day: Int) {
    guard (1...12).contains(month), day >= 1, day <= Self.daysInMonth(month, year: year) else {
      return nil
    }
    let y = year - (month <= 2 ? 1 : 0)
    let era = (y >= 0 ? y : y - 399) / 400
    let yoe = y - era * 400
    let mp = month + (month > 2 ? -3 : 9)
    let doy = (153 * mp + 2) / 5 + day - 1
    let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy
    self.rawValue = era * 146_097 + doe - 719_468
  }

  /// Proleptic Gregorian ordinal (`date.toordinal()` parity).
  public var gregorianOrdinal: Int {
    Self.unixEpochOrdinal + rawValue
  }

  /// Exact `(year, month, day)` triple in the proleptic Gregorian calendar.
  public var civilDate: (year: Int, month: Int, day: Int) {
    let z = rawValue + 719_468
    let era = (z >= 0 ? z : z - 146_096) / 146_097
    let doe = z - era * 146_097
    let yoe = (doe - doe / 1_460 + doe / 36_524 - doe / 146_096) / 365
    let y = yoe + era * 400
    let doy = doe - (365 * yoe + yoe / 4 - yoe / 100)
    let mp = (5 * doy + 2) / 153
    let d = doy - (153 * mp + 2) / 5 + 1
    let m = mp < 10 ? mp + 3 : mp - 9
    return (year: y + (m <= 2 ? 1 : 0), month: m, day: d)
  }

  /// Midnight `00:00:00 UTC` at the start of this day.
  public var startOfDay: Date {
    Date(timeIntervalSince1970: TimeInterval(rawValue) * Self.secondsPerDay)
  }

  /// The last instant before the next UTC day (`startOfDay + 86_399.999`).
  public var endOfDay: Date {
    Date(timeIntervalSince1970: TimeInterval(rawValue + 1) * Self.secondsPerDay - 0.001)
  }

  /// Compact `YYYYMMDD` integer representation.
  public var yyyymmdd: Int {
    let c = civilDate
    return c.year * 10_000 + c.month * 100 + c.day
  }

  /// True when `self` is exactly one day after `other`.
  public func isConsecutive(after other: UTCDay) -> Bool {
    rawValue == other.rawValue + 1
  }

  /// High-avalanche deterministic 64-bit seed derived via SplitMix64 mixing.
  ///
  /// Unlike raw `day ^ salt`, consecutive days produce statistically uncorrelated seeds.
  public func seed(salt: UInt64 = 0x4441_494C_595F_5241) -> UInt64 {
    var z = UInt64(bitPattern: Int64(rawValue)) &+ salt &+ 0x9E37_79B9_7F4A_7C15
    z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
    z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
    return z ^ (z >> 31)
  }

  public static func < (lhs: UTCDay, rhs: UTCDay) -> Bool {
    lhs.rawValue < rhs.rawValue
  }

  public func distance(to other: UTCDay) -> Int {
    other.rawValue - rawValue
  }

  public func advanced(by n: Int) -> UTCDay {
    UTCDay(rawValue: rawValue + n)
  }

  /// Whether `year` is a leap year in the Gregorian calendar.
  public static func isLeapYear(_ year: Int) -> Bool {
    (year % 4 == 0 && year % 100 != 0) || (year % 400 == 0)
  }

  /// Number of days in `month` (1 to 12) of `year`.
  public static func daysInMonth(_ month: Int, year: Int) -> Int {
    switch month {
    case 1, 3, 5, 7, 8, 10, 12: 31
    case 4, 6, 9, 11: 30
    case 2: isLeapYear(year) ? 29 : 28
    default: 0
    }
  }
}

/// Injectable UTC clock for deterministic testing of midnight rollovers and streaks.
public protocol UTCClock: Sendable {
  /// The current instant.
  func now() -> Date
}

extension UTCClock {
  /// The UTC day that contains the current instant.
  public var today: UTCDay { UTCDay(date: now()) }
}

/// Live system clock.
public struct SystemUTCClock: UTCClock {
  /// Creates a clock that reads the system time.
  public init() {}
  public func now() -> Date { Date() }
}

/// Fixed clock for deterministic tests and previews.
public struct FixedUTCClock: UTCClock {
  /// The instant this clock always reports.
  public let date: Date
  /// Creates a clock stopped at `date`.
  public init(date: Date) { self.date = date }
  public func now() -> Date { date }
}

/// Reusable, idempotent daily streak and best-score tracker.
public struct DailyStreak: Equatable, Codable, Sendable {
  /// The most recent day recorded as completed, if any.
  public private(set) var lastCompletedDay: UTCDay?
  /// Number of consecutive days completed up to `lastCompletedDay`.
  public private(set) var currentStreak: Int
  /// The longest run of consecutive days so far.
  public private(set) var longestStreak: Int
  /// The highest score recorded.
  public private(set) var bestScore: Int

  /// Restores a streak from saved values, or starts an empty one.
  public init(
    lastCompletedDay: UTCDay? = nil,
    currentStreak: Int = 0,
    longestStreak: Int = 0,
    bestScore: Int = 0
  ) {
    self.lastCompletedDay = lastCompletedDay
    self.currentStreak = max(0, currentStreak)
    self.longestStreak = max(self.currentStreak, longestStreak)
    self.bestScore = max(0, bestScore)
  }

  /// Records completion for `day`.
  ///
  /// Returns `true` when this call counts as a new daily completion (never double-counts
  /// the same day or backwards clock drift), while still updating `bestScore` if improved.
  @discardableResult
  public mutating func record(day: UTCDay, score: Int = 0) -> Bool {
    let sanitizedScore = max(0, score)
    bestScore = max(bestScore, sanitizedScore)

    guard let last = lastCompletedDay else {
      lastCompletedDay = day
      currentStreak = 1
      longestStreak = max(longestStreak, 1)
      return true
    }

    if day <= last {
      return false
    }

    currentStreak = day.isConsecutive(after: last) ? currentStreak + 1 : 1
    longestStreak = max(longestStreak, currentStreak)
    lastCompletedDay = day
    return true
  }
}
