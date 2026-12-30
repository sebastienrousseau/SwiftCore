// SPDX-FileCopyrightText: 2026 Sebastien Rousseau
// SPDX-License-Identifier: Apache-2.0 OR MIT

import Foundation

@_cdecl("LLVMFuzzerTestOneInput")
public func fuzzOneInput(_ data: UnsafePointer<UInt8>, _ size: Int) -> Int32 {
  let bytes = Array(UnsafeBufferPointer(start: data, count: size))
  guard !bytes.isEmpty else { return 0 }

  let rawData = Data(bytes)
  let seed = bytes.prefix(8).reduce(UInt64(0)) { ($0 << 8) | UInt64($1) }

  var rng = SeededRandomNumberGenerator(seed: seed)
  _ = rng.next()
  _ = rng.nextDouble()
  _ = rng.nextInt(in: -100...100)

  var digest = StateDigest()
  digest.append(bytes: bytes)
  if let text = String(bytes: bytes, encoding: .utf8) {
    digest.append(text)
  }

  let day = UTCDay(rawValue: Int(truncatingIfNeeded: seed % 100_000))
  _ = day.civilDate
  _ = day.seed()

  var bag = ShuffledBag(items: Array(bytes.prefix(16)), seed: seed)
  _ = bag.next()

  struct Payload: Codable { let value: Int }
  _ = try? VersionedEnvelope.decode(Payload.self, from: rawData, currentVersion: 1)
  return 0
}
