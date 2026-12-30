// SPDX-FileCopyrightText: 2026 Sebastien Rousseau
// SPDX-License-Identifier: Apache-2.0 OR MIT

import Foundation

/// Pure-Swift leading-edge throttle gate driven by an injectable `UTCClock`.
///
/// Zero `Timer`, GCD, or runloop coupling: it works identically on Apple platforms,
/// Linux, and WebAssembly.
public struct ThrottleGate: Sendable {
  /// Shortest time between two accepted calls, in seconds.
  public let interval: TimeInterval
  private let clock: any UTCClock
  private var lastAllowed: Date?

  /// Creates a gate that measures time with `clock`.
  public init(interval: TimeInterval, clock: any UTCClock = SystemUTCClock()) {
    self.interval = max(0.0, interval)
    self.clock = clock
  }

  /// Returns `true` if enough time has elapsed since the previous allowed event.
  @discardableResult
  public mutating func shouldAllow() -> Bool {
    let now = clock.now()
    guard let last = lastAllowed else {
      lastAllowed = now
      return true
    }
    guard now.timeIntervalSince(last) >= interval else {
      return false
    }
    lastAllowed = now
    return true
  }

  /// Resets the gate so the next call is allowed immediately.
  public mutating func reset() {
    lastAllowed = nil
  }
}

/// Pure-Swift trailing-edge debounce window driven by an injectable `UTCClock`.
public struct DebounceWindow: Sendable {
  /// How long, in seconds, events must stop before the window is quiet.
  public let quietPeriod: TimeInterval
  private let clock: any UTCClock
  private var lastTrigger: Date?

  /// Creates a window that measures time with `clock`.
  public init(quietPeriod: TimeInterval, clock: any UTCClock = SystemUTCClock()) {
    self.quietPeriod = max(0.0, quietPeriod)
    self.clock = clock
  }

  /// Records a new event and resets the quiet window.
  public mutating func trigger() {
    lastTrigger = clock.now()
  }

  /// Returns `true` once the quiet period has elapsed since the last `trigger()`,
  /// consuming the pending event.
  @discardableResult
  public mutating func pollReady() -> Bool {
    guard let last = lastTrigger else { return false }
    guard clock.now().timeIntervalSince(last) >= quietPeriod else { return false }
    lastTrigger = nil
    return true
  }

  /// True while an event is waiting for the quiet period to finish.
  public var isPending: Bool { lastTrigger != nil }

  /// Cancels any pending event.
  public mutating func reset() {
    lastTrigger = nil
  }
}
