// SPDX-FileCopyrightText: 2026 Sebastien Rousseau
// SPDX-License-Identifier: Apache-2.0 OR MIT

import Foundation

/// Typed failures emitted by `VersionedEnvelope` during decoding or migration.
public enum EnvelopeError: Error, Equatable, Sendable {
  /// The data is not a valid envelope, or its payload cannot be decoded.
  case corruptData
  /// The payload does not match the checksum stored with it.
  case checksumMismatch(expected: UInt64, actual: UInt64)
  /// A schema version below 1.
  case invalidSchemaVersion(Int)
  /// The data was written by a newer schema than this code supports.
  case unsupportedFutureVersion(found: Int, supported: Int)
  /// No migration was supplied for one step between the stored and current versions.
  case missingMigration(from: Int, to: Int)
}

/// A single step transforming canonical JSON payload bytes from `fromVersion` to `fromVersion + 1`.
public struct SchemaMigration: Sendable {
  /// The schema version this step reads; it writes the next one.
  public let fromVersion: Int
  /// Rewrites the payload bytes from one version to the next.
  public let transform: @Sendable (Data) throws -> Data

  /// Creates a step from `fromVersion` to the version after it.
  public init(fromVersion: Int, transform: @escaping @Sendable (Data) throws -> Data) {
    self.fromVersion = fromVersion
    self.transform = transform
  }
}

/// Integrity-checked, forward-migrating persistence envelope.
///
/// Stores canonical sorted-key JSON payload bytes along with an FNV-1a checksum so
/// truncated, corrupted, or tampered saves are detected cleanly instead of failing silently.
public struct VersionedEnvelope: Codable, Equatable, Sendable {
  /// The schema version the payload was written with.
  public let schemaVersion: Int
  /// FNV-1a digest of `payloadData`.
  public let checksum: UInt64
  /// The payload as JSON with sorted keys.
  public let payloadData: Data

  /// Encodes `payload` and records its version and checksum.
  public init<Payload: Encodable>(schemaVersion: Int, payload: Payload) throws {
    guard schemaVersion >= 1 else {
      throw EnvelopeError.invalidSchemaVersion(schemaVersion)
    }
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.sortedKeys]
    let bytes = try encoder.encode(payload)
    self.schemaVersion = schemaVersion
    self.payloadData = bytes
    self.checksum = StateDigest.hash(bytes: bytes)
  }

  /// Encodes the full envelope to canonical JSON data.
  public func encoded() throws -> Data {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.sortedKeys]
    return try encoder.encode(self)
  }

  /// Decodes `data`, verifies its integrity checksum, runs any chained migrations
  /// from the stored version up to `currentVersion`, and decodes `Payload`.
  public static func decode<Payload: Decodable>(
    _ type: Payload.Type,
    from data: Data,
    currentVersion: Int,
    migrations: [SchemaMigration] = []
  ) throws -> Payload {
    guard currentVersion >= 1 else {
      throw EnvelopeError.invalidSchemaVersion(currentVersion)
    }
    guard hasSafeJSONNestingDepth(data, maxDepth: maxJSONNestingDepth) else {
      throw EnvelopeError.corruptData
    }
    guard let envelope = try? JSONDecoder().decode(Self.self, from: data) else {
      throw EnvelopeError.corruptData
    }
    guard envelope.schemaVersion >= 1 else {
      throw EnvelopeError.invalidSchemaVersion(envelope.schemaVersion)
    }
    let actualChecksum = StateDigest.hash(bytes: envelope.payloadData)
    guard actualChecksum == envelope.checksum else {
      throw EnvelopeError.checksumMismatch(expected: envelope.checksum, actual: actualChecksum)
    }
    guard envelope.schemaVersion <= currentVersion else {
      throw EnvelopeError.unsupportedFutureVersion(
        found: envelope.schemaVersion,
        supported: currentVersion
      )
    }

    var workingData = envelope.payloadData
    var version = envelope.schemaVersion
    let lookup = Dictionary(uniqueKeysWithValues: migrations.map { ($0.fromVersion, $0) })

    while version < currentVersion {
      guard let migration = lookup[version] else {
        throw EnvelopeError.missingMigration(from: version, to: version + 1)
      }
      workingData = try migration.transform(workingData)
      version += 1
    }

    guard hasSafeJSONNestingDepth(workingData, maxDepth: maxJSONNestingDepth) else {
      throw EnvelopeError.corruptData
    }
    do {
      return try JSONDecoder().decode(type, from: workingData)
    } catch {
      throw EnvelopeError.corruptData
    }
  }

  /// Maximum permitted JSON container nesting depth before calling `JSONDecoder`.
  static let maxJSONNestingDepth = 32

  /// Guards against stack-overflow crashes in recursive JSON scanners on malicious input.
  static func hasSafeJSONNestingDepth(_ data: Data, maxDepth: Int) -> Bool {
    var depth = 0
    var inString = false
    var escaped = false
    for byte in data {
      if inString {
        if escaped {
          escaped = false
        } else if byte == 0x5C {  // '\'
          escaped = true
        } else if byte == 0x22 {  // '"'
          inString = false
        }
        continue
      }
      switch byte {
      case 0x22:  // '"'
        inString = true
      case 0x5B, 0x7B:  // '[' or '{'
        depth += 1
        if depth > maxDepth { return false }
      case 0x5D, 0x7D:  // ']' or '}'
        if depth > 0 { depth -= 1 }
      default:
        break
      }
    }
    return true
  }
}
