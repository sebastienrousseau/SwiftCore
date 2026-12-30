// SPDX-FileCopyrightText: 2026 Sebastien Rousseau
// SPDX-License-Identifier: Apache-2.0 OR MIT

#if canImport(Darwin)
  import Darwin
#elseif canImport(Glibc)
  import Glibc
#elseif canImport(Musl)
  import Musl
#elseif canImport(WASILibc)
  import WASILibc
#endif

/// Exponential low-pass filter for smoothing noisy sensor, pointer, or envelope signals.
public struct LowPassFilter: Equatable, Sendable {
  /// Smoothing factor: 1 follows the input exactly, values near 0 smooth heavily.
  public let alpha: Double
  /// The last output, or `nil` before the first sample.
  public private(set) var value: Double?

  /// Creates a filter with a fixed smoothing factor.
  public init(alpha: Double) {
    self.alpha = min(max(alpha, 0.0), 1.0)
  }

  /// Creates a low-pass filter from cutoff frequency (Hz) and sampling interval (seconds).
  public init(cutoffFrequency: Double, deltaTime: Double) {
    let dt = max(deltaTime, 1e-6)
    let rc = 1.0 / (2.0 * Double.pi * max(cutoffFrequency, 1e-6))
    self.alpha = dt / (rc + dt)
  }

  /// Filters one sample and returns the smoothed value.
  @discardableResult
  public mutating func process(_ sample: Double) -> Double {
    guard sample.isFinite else { return value ?? 0 }
    guard let current = value else {
      value = sample
      return sample
    }
    let next = current + alpha * (sample - current)
    value = next
    return next
  }

  /// Forgets all previous samples.
  public mutating func reset() {
    value = nil
  }
}

/// First-order high-pass filter for removing slow drift or DC offset.
public struct HighPassFilter: Equatable, Sendable {
  /// Filter factor: the share of each change that passes through.
  public let alpha: Double
  private var lastInput: Double?
  /// The last output.
  public private(set) var value: Double = 0

  /// Creates a filter with a fixed factor.
  public init(alpha: Double) {
    self.alpha = min(max(alpha, 0.0), 1.0)
  }

  /// Filters one sample and returns its fast-changing part.
  @discardableResult
  public mutating func process(_ sample: Double) -> Double {
    guard sample.isFinite else { return value }
    guard let previousInput = lastInput else {
      lastInput = sample
      value = 0
      return 0
    }
    let next = alpha * (value + sample - previousInput)
    lastInput = sample
    value = next
    return next
  }

  /// Forgets all previous samples.
  public mutating func reset() {
    lastInput = nil
    value = 0
  }
}

/// Adaptive One Euro Filter (Casiez et al., CHI 2012):
/// heavy jitter suppression when movement is slow, minimal lag when movement is fast.
public struct OneEuroFilter: Equatable, Sendable {
  /// Cutoff frequency for a still signal, in hertz; lower removes more jitter.
  public let minCutoff: Double
  /// How fast the cutoff rises with speed; higher reduces lag.
  public let beta: Double
  /// Cutoff frequency for the speed estimate, in hertz.
  public let derivativeCutoff: Double

  private var xFilter: LowPassFilter
  private var dxFilter: LowPassFilter
  private var lastInput: Double?

  /// Creates a filter with the given cutoffs and speed coefficient.
  public init(minCutoff: Double = 1.0, beta: Double = 0.007, derivativeCutoff: Double = 1.0) {
    self.minCutoff = max(minCutoff, 1e-6)
    self.beta = max(beta, 0.0)
    self.derivativeCutoff = max(derivativeCutoff, 1e-6)
    self.xFilter = LowPassFilter(alpha: 1.0)
    self.dxFilter = LowPassFilter(alpha: 1.0)
  }

  /// Filters one sample taken `deltaTime` seconds after the previous one.
  @discardableResult
  public mutating func process(_ sample: Double, deltaTime: Double) -> Double {
    guard sample.isFinite else { return xFilter.value ?? 0 }
    let dt = max(deltaTime, 1e-6)
    guard let previous = lastInput else {
      lastInput = sample
      return xFilter.process(sample)
    }
    let rawDerivative = (sample - previous) / dt
    lastInput = sample
    let dAlpha = Self.smoothingFactor(cutoff: derivativeCutoff, deltaTime: dt)
    dxFilter = LowPassFilter(alpha: dAlpha)
    let smoothedDerivative = dxFilter.process(rawDerivative)
    let cutoff = minCutoff + beta * abs(smoothedDerivative)
    let xAlpha = Self.smoothingFactor(cutoff: cutoff, deltaTime: dt)
    let prevValue = xFilter.value
    xFilter = LowPassFilter(alpha: xAlpha)
    if let prevValue {
      _ = xFilter.process(prevValue)
    }
    return xFilter.process(sample)
  }

  /// Forgets all previous samples.
  public mutating func reset() {
    xFilter.reset()
    dxFilter.reset()
    lastInput = nil
  }

  private static func smoothingFactor(cutoff: Double, deltaTime: Double) -> Double {
    let r = 2.0 * Double.pi * cutoff * deltaTime
    return r / (r + 1.0)
  }
}
