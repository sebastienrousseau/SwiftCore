// SPDX-FileCopyrightText: 2026 Sebastien Rousseau
// SPDX-License-Identifier: Apache-2.0 OR MIT

import Foundation

/// Jitter strategy for exponential retry backoff (AWS Architecture Blog standard).
public enum BackoffJitter: Equatable, Sendable {
  /// Wait exactly the computed delay.
  case none
  /// Wait a random time between zero and the computed delay.
  case full
  /// Wait half the computed delay plus a random time up to the other half.
  case equal
}

/// Deterministic exponential backoff schedule with configurable cap and jitter.
public struct BackoffSchedule: Sendable {
  /// Delay before the first retry, in seconds, before jitter.
  public let baseDelay: TimeInterval
  /// Factor the delay grows by after each attempt.
  public let multiplier: Double
  /// Longest delay, in seconds, whatever the attempt number.
  public let maxDelay: TimeInterval
  /// Number of attempts after which the schedule gives no further delay.
  public let maxAttempts: Int
  /// How each delay is randomised.
  public let jitter: BackoffJitter

  private var rng: SeededRandomNumberGenerator

  /// Creates a schedule; out-of-range arguments are clamped to usable values.
  public init(
    baseDelay: TimeInterval = 0.25,
    multiplier: Double = 2.0,
    maxDelay: TimeInterval = 30.0,
    maxAttempts: Int = 6,
    jitter: BackoffJitter = .full,
    seed: UInt64 = 0xBADC_0FFE_E000_0001
  ) {
    self.baseDelay = max(0.0, baseDelay)
    self.multiplier = max(1.0, multiplier)
    self.maxDelay = max(self.baseDelay, maxDelay)
    self.maxAttempts = max(1, maxAttempts)
    self.jitter = jitter
    self.rng = SeededRandomNumberGenerator(seed: seed)
  }

  /// Computes the delay for zero-based `attempt`, or `nil` when `attempt >= maxAttempts`.
  public mutating func delay(forAttempt attempt: Int) -> TimeInterval? {
    guard attempt >= 0, attempt < maxAttempts else { return nil }
    let raw = baseDelay * pow(multiplier, Double(attempt))
    let capped = min(raw.isFinite ? raw : maxDelay, maxDelay)
    switch jitter {
    case .none:
      return capped
    case .full:
      return rng.nextDouble() * capped
    case .equal:
      let half = capped * 0.5
      return half + rng.nextDouble() * half
    }
  }
}

#if canImport(Darwin)
  import Darwin
#elseif canImport(Glibc)
  import Glibc
#elseif canImport(Musl)
  import Musl
#elseif canImport(WASILibc)
  import WASILibc
#endif
