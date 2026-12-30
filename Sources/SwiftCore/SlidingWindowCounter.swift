// SPDX-FileCopyrightText: 2026 Sebastien Rousseau
// SPDX-License-Identifier: Apache-2.0 OR MIT

import Foundation

/// Exact sliding-window event counter driven by an injectable `UTCClock`.
///
/// Tracks event timestamps within the trailing `windowDuration` seconds,
/// evicting expired events lazily on query or insertion.
public struct SlidingWindowCounter: Sendable {
  /// Length of the window, in seconds.
  public let windowDuration: TimeInterval
  private let clock: any UTCClock
  private var timestamps: [TimeInterval] = []
  private var head: Int = 0

  /// Creates an empty counter that measures time with `clock`.
  public init(windowDuration: TimeInterval, clock: any UTCClock = SystemUTCClock()) {
    self.windowDuration = (windowDuration.isFinite && windowDuration > 0) ? windowDuration : 1.0
    self.clock = clock
  }

  /// Records a single event at the current clock timestamp.
  public mutating func record() {
    let now = clock.now().timeIntervalSince1970
    prune(asOf: now)
    timestamps.append(now)
  }

  /// Number of events recorded within `[now - windowDuration, now]`.
  public mutating func count() -> Int {
    prune(asOf: clock.now().timeIntervalSince1970)
    return timestamps.count - head
  }

  /// Removes all recorded events.
  public mutating func reset() {
    timestamps.removeAll(keepingCapacity: true)
    head = 0
  }

  private mutating func prune(asOf now: TimeInterval) {
    let cutoff = now - windowDuration
    while head < timestamps.count && timestamps[head] <= cutoff {
      head += 1
    }
    if head > 0 && head * 2 >= timestamps.count {
      timestamps.removeFirst(head)
      head = 0
    }
  }
}
