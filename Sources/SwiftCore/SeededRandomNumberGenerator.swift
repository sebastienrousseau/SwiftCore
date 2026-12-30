// SPDX-FileCopyrightText: 2026 Sebastien Rousseau
// SPDX-License-Identifier: Apache-2.0 OR MIT

/// Deterministic, `Sendable`, `Codable`, wasm32-safe SplitMix64 PRNG.
///
/// Supports snapshot/restore (`Codable` state) and domain-separated sub-stream
/// forking so changing one subsystem (e.g. audio variation) never perturbs another
/// (e.g. spawn cadence or loot rolls).
public struct SeededRandomNumberGenerator: RandomNumberGenerator, Equatable, Codable, Sendable {
  /// The generator's whole state; save it to resume the sequence.
  public private(set) var state: UInt64
  private var cachedGaussian: Double?

  /// Creates a generator whose sequence is fixed by `seed`.
  public init(seed: UInt64) {
    self.state = seed
    self.cachedGaussian = nil
  }

  public mutating func next() -> UInt64 {
    state &+= 0x9E37_79B9_7F4A_7C15
    var value = state
    value = (value ^ (value >> 30)) &* 0xBF58_476D_1CE4_E5B9
    value = (value ^ (value >> 27)) &* 0x94D0_49BB_1331_11EB
    return value ^ (value >> 31)
  }

  /// Derives an independent deterministic child generator scoped to `domain`.
  /// Does not advance `self`.
  public func fork(domain: UInt64) -> SeededRandomNumberGenerator {
    var mixed = state ^ (domain &* 0x9E37_79B9_7F4A_7C15)
    mixed = (mixed ^ (mixed >> 30)) &* 0xBF58_476D_1CE4_E5B9
    mixed = (mixed ^ (mixed >> 27)) &* 0x94D0_49BB_1331_11EB
    return SeededRandomNumberGenerator(seed: mixed ^ (mixed >> 31))
  }

  /// Uniform IEEE-754 `Double` in `[0, 1)` with full 53-bit mantissa precision.
  public mutating func nextDouble() -> Double {
    Double(next() >> 11) * (1.0 / Double(UInt64(1) << 53))
  }

  /// Uniform `Bool` that returns `true` with probability `p` (clamped to `0...1`).
  public mutating func nextBool(probability: Double = 0.5) -> Bool {
    if probability <= 0 { return false }
    if probability >= 1 { return true }
    return nextDouble() < probability
  }

  /// Unbiased integer in `range` using rejection sampling (zero modulo bias).
  public mutating func nextInt(in range: ClosedRange<Int>) -> Int {
    let lower = range.lowerBound
    let upper = range.upperBound
    let span = UInt64(bitPattern: Int64(upper) &- Int64(lower)) &+ 1
    if span == 0 {
      return Int(truncatingIfNeeded: next())
    }
    let threshold = (0 &- span) % span
    var raw = next()
    while raw < threshold {
      raw = next()
    }
    return Int(Int64(lower) &+ Int64(raw % span))
  }

  /// Standard normal sample `N(0, 1)` via cached Box-Muller transform.
  public mutating func nextGaussian() -> Double {
    if let cached = cachedGaussian {
      cachedGaussian = nil
      return cached
    }
    var u1 = nextDouble()
    while u1 <= 1e-12 { u1 = nextDouble() }
    let u2 = nextDouble()
    let radius = (-2.0 * log(u1)).squareRoot()
    let theta = 2.0 * Double.pi * u2
    cachedGaussian = radius * sin(theta)
    return radius * cos(theta)
  }

  /// Uniformly picks an element from `collection`, or `nil` when empty.
  public mutating func pick<C: RandomAccessCollection>(from collection: C) -> C.Element?
  where C.Index == Int {
    guard !collection.isEmpty else { return nil }
    let offset = nextInt(in: 0...(collection.count - 1))
    return collection[collection.startIndex + offset]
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
