// SPDX-FileCopyrightText: 2026 Sebastien Rousseau
// SPDX-License-Identifier: Apache-2.0 OR MIT

import Foundation

/// Deterministic token-bucket rate limiter driven by an injectable `UTCClock`.
///
/// Suitable for API throttling, analytics batching, and notification rate caps
/// across Apple platforms, Linux, and WebAssembly without timers or runloops.
public struct TokenBucket: Sendable {
  /// Largest number of tokens the bucket holds.
  public let capacity: Double
  /// Tokens added each second.
  public let refillRatePerSecond: Double

  private let clock: any UTCClock
  private var tokens: Double
  private var lastRefill: Date

  /// Creates a full bucket that refills by the time `clock` reports.
  public init(
    capacity: Double,
    refillRatePerSecond: Double,
    initialTokens: Double? = nil,
    clock: any UTCClock = SystemUTCClock()
  ) {
    let cap = max(1.0, capacity)
    self.capacity = cap
    self.refillRatePerSecond = max(1e-6, refillRatePerSecond)
    self.clock = clock
    self.tokens = min(cap, max(0.0, initialTokens ?? cap))
    self.lastRefill = clock.now()
  }

  /// Current available tokens after refilling up to `clock.now()`.
  public mutating func availableTokens() -> Double {
    refill()
    return tokens
  }

  /// Attempts to consume `count` tokens. Returns `true` if allowed.
  @discardableResult
  public mutating func tryConsume(_ count: Double = 1.0) -> Bool {
    guard count > 0 else { return true }
    refill()
    guard tokens >= count else { return false }
    tokens -= count
    return true
  }

  /// Seconds until `count` tokens will be available (`0` if immediately available).
  public mutating func waitTime(for count: Double = 1.0) -> TimeInterval {
    guard count > 0 else { return 0 }
    refill()
    let deficit = count - tokens
    guard deficit > 0 else { return 0 }
    return deficit / refillRatePerSecond
  }

  /// Resets the bucket to full capacity at the current clock timestamp.
  public mutating func reset() {
    tokens = capacity
    lastRefill = clock.now()
  }

  private mutating func refill() {
    let now = clock.now()
    let elapsed = now.timeIntervalSince(lastRefill)
    if elapsed > 0 {
      tokens = min(capacity, tokens + elapsed * refillRatePerSecond)
      lastRefill = now
    }
  }
}
