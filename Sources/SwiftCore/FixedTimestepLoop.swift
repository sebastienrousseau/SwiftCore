// SPDX-FileCopyrightText: 2026 Sebastien Rousseau
// SPDX-License-Identifier: Apache-2.0 OR MIT

/// Deterministic fixed-timestep accumulator with spiral-of-death clamping
/// and interpolation alpha for smooth rendering across variable refresh rates.
public struct FixedTimestepLoop: Equatable, Sendable {
  /// Length of one simulation step, in seconds.
  public let fixedDelta: Double
  /// Longest frame time accepted, in seconds; anything above it is dropped.
  public let maxFrameDelta: Double
  /// Frame time not yet consumed by a step, in seconds.
  public private(set) var accumulator: Double = 0
  /// Simulated time so far, in seconds.
  public private(set) var totalSimulatedTime: Double = 0
  /// Number of steps run so far.
  public private(set) var totalSteps: UInt64 = 0

  /// Creates a loop with a step of `fixedDelta` and a frame limit of `maxFrameDelta`.
  public init(fixedDelta: Double = 1.0 / 60.0, maxFrameDelta: Double = 0.25) {
    self.fixedDelta = (fixedDelta.isFinite && fixedDelta > 0) ? fixedDelta : 1.0 / 60.0
    self.maxFrameDelta =
      (maxFrameDelta.isFinite && maxFrameDelta >= self.fixedDelta) ? maxFrameDelta : self.fixedDelta
  }

  /// Fractional progress into the next simulation step, in `[0, 1)`.
  public var interpolationAlpha: Double {
    accumulator / fixedDelta
  }

  /// Advances the accumulator by `frameDelta` (clamped to `[0, maxFrameDelta]`)
  /// and returns the exact number of fixed simulation steps to run.
  public mutating func advance(by frameDelta: Double) -> Int {
    guard frameDelta.isFinite, frameDelta > 0 else { return 0 }
    let clamped = min(frameDelta, maxFrameDelta)
    accumulator += clamped
    var steps = 0
    while accumulator >= fixedDelta {
      accumulator -= fixedDelta
      totalSimulatedTime += fixedDelta
      totalSteps &+= 1
      steps += 1
    }
    return steps
  }

  /// Clears accumulated time, elapsed simulation time, and step count.
  public mutating func reset() {
    accumulator = 0
    totalSimulatedTime = 0
    totalSteps = 0
  }
}
