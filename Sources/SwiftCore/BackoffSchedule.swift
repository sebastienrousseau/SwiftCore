// SPDX-FileCopyrightText: 2026 Sebastien Rousseau
// SPDX-License-Identifier: Apache-2.0 OR MIT

import Foundation

/// Jitter strategy for exponential retry backoff (AWS Architecture Blog standard).
public enum BackoffJitter: Equatable, Sendable {
  case none
  case full
  case equal
}

/// Deterministic exponential backoff schedule with configurable cap and jitter.
public struct BackoffSchedule: Sendable {
  public let baseDelay: TimeInterval
  public let multiplier: Double
  public let maxDelay: TimeInterval
  public let maxAttempts: Int
  public let jitter: BackoffJitter

  private var rng: SeededRandomNumberGenerator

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
