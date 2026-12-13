<!-- SPDX-FileCopyrightText: 2026 Sebastien Rousseau -->
<!-- SPDX-License-Identifier: Apache-2.0 OR MIT -->

# Architecture

SwiftCore is a zero-dependency, pure-Swift 6.2 library designed for deterministic behavior across Apple platforms, Linux, and WebAssembly.

## Modules

- `DailyClock.swift`: `UTCDay`, `UTCClock`, `SystemUTCClock`, `FixedUTCClock`, and `DailyStreak`.
- `SeededRandomNumberGenerator.swift`: SplitMix64 PRNG with `Codable` state, domain forking, unbiased integer sampling, and Box-Muller Gaussian generation.
- `StateDigest.swift`: canonical little-endian FNV-1a checksum builder with length-prefixed framing and IEEE-754 special-value canonicalization.
- `ShuffledBag.swift`: Fisher-Yates bag shuffler with refill-boundary anti-repeat guard and validated `Snapshot` persistence.
- `VersionedEnvelope.swift`: integrity-checked, forward-migrating `Codable` persistence wrapper.
