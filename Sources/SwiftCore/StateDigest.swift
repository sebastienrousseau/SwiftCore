// SPDX-FileCopyrightText: 2026 Sebastien Rousseau
// SPDX-License-Identifier: Apache-2.0 OR MIT

/// Zero-allocation, deterministic 64-bit FNV-1a digest builder for cross-platform
/// replay verification, persistence integrity checks, and cache keying.
public struct StateDigest: Sendable, Equatable, Hashable {
  /// The standard 64-bit FNV-1a starting value.
  public static let offsetBasis: UInt64 = 0xCBF2_9CE4_8422_2325
  /// The standard 64-bit FNV-1a multiplier.
  public static let prime: UInt64 = 0x0000_0100_0000_01B3

  @usableFromInline var _value: UInt64
  /// The digest of everything appended so far.
  public var value: UInt64 { _value }

  /// Creates an empty digest that starts from `offsetBasis`.
  public init(offsetBasis: UInt64 = StateDigest.offsetBasis) {
    self._value = offsetBasis
  }

  /// Mixes a single byte.
  @inlinable
  public mutating func append(byte: UInt8) {
    _value ^= UInt64(byte)
    _value &*= Self.prime
  }

  /// Mixes a `UInt64` in canonical little-endian byte order.
  @inlinable
  public mutating func append(_ word: UInt64) {
    var le = word.littleEndian
    for _ in 0..<8 {
      append(byte: UInt8(truncatingIfNeeded: le))
      le >>= 8
    }
  }

  /// Mixes an `Int` as a canonical 64-bit two's-complement word.
  @inlinable
  public mutating func append(_ integer: Int) {
    append(UInt64(bitPattern: Int64(integer)))
  }

  /// Mixes a `Bool` as a single canonical byte (`0` or `1`).
  @inlinable
  public mutating func append(_ flag: Bool) {
    append(byte: flag ? 1 : 0)
  }

  /// Mixes raw bytes with a leading 64-bit length prefix to prevent boundary collisions.
  public mutating func append<S: Sequence>(bytes: S) where S.Element == UInt8 {
    let buffer = Array(bytes)
    append(UInt64(buffer.count))
    for byte in buffer {
      append(byte: byte)
    }
  }

  /// Mixes UTF-8 string bytes with a leading length prefix (`("ab","c") != ("a","bc")`).
  public mutating func append(_ string: String) {
    let utf8 = string.utf8
    append(UInt64(utf8.count))
    for byte in utf8 {
      append(byte: byte)
    }
  }

  /// Canonicalizes and mixes a `Double`:
  /// - `-0.0` normalizes to `+0.0`
  /// - `NaN`, `+∞`, and `-∞` map to distinct stable sentinels
  /// - Finite values are clamped before `Int64` conversion so quantization never traps
  public mutating func append(quantized number: Double, scale: Double = 1_000_000) {
    if number.isNaN {
      append(byte: 0x01)
      return
    }
    if number.isInfinite {
      append(byte: number > 0 ? 0x02 : 0x03)
      return
    }
    append(byte: 0x00)
    let normalized = number == 0 ? 0.0 : number
    let scaled = (normalized * scale).rounded()
    let clamped = min(max(scaled, Double(Int64.min / 2)), Double(Int64.max / 2))
    append(UInt64(bitPattern: Int64(clamped)))
  }

  /// Fixed 16-character lowercase hexadecimal representation without `String(format:)`.
  public var hexString: String {
    let digits = Array("0123456789abcdef".utf8)
    var output = [UInt8](repeating: 0, count: 16)
    var remaining = value
    for index in stride(from: 15, through: 0, by: -1) {
      output[index] = digits[Int(remaining & 0xF)]
      remaining >>= 4
    }
    return String(decoding: output, as: UTF8.self)
  }

  /// Convenience one-shot digest for a byte sequence.
  public static func hash<S: Sequence>(bytes: S) -> UInt64 where S.Element == UInt8 {
    var digest = StateDigest()
    for byte in bytes {
      digest.append(byte: byte)
    }
    return digest.value
  }
}
