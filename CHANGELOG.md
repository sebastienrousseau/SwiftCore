<!-- SPDX-FileCopyrightText: 2026 Sebastien Rousseau -->
<!-- SPDX-License-Identifier: Apache-2.0 OR MIT -->

# Changelog

All notable changes to SwiftCore will be documented in this file.

The format is based on Keep a Changelog, and this project adheres to Semantic Versioning.

## [0.0.6] - 2026-12-30

### Added

- **Every public symbol is documented**: 91 had no comment. `make docs` builds the DocC reference and fails on a new one without a comment.
- **One command runs every check**: `make check` compares the public API with the last release, enforces 100% coverage, runs the README's own code in a new package, replays the fuzz corpus and rebuilds the release archive byte for byte. CI runs the same targets, on Swift 6.2 and 6.4.
- Migration guide, toolchain and packaging policies, issue forms, and a SwiftPM dependency baseline that may only shrink.
- Releases verify the signed tag before building, and carry an SPDX bill of materials.

### Changed

- **Depend on it with `.upToNextMinor(from:)`**: a stray `v0.2.0` tag, which is the same code as 0.0.4, made `from: "0.0.1"` resolve to it instead of a newer 0.0.x. The README and the migration guide say what to write.
- Updated the GitHub Actions, including `softprops/action-gh-release` 3.1.1.

### Fixed

- **Deeply nested JSON no longer crashes the envelope decoder**: `VersionedEnvelope.decode` rejects it as corrupt before `JSONDecoder` reads it.
- CI ran the tests with coverage but never enforced the 100% the README claims; it does now.
- `actionlint` findings no longer pass unnoticed.

## [0.0.5] - 2026-12-13

### Added

- `FixedTimestepLoop` deterministic fixed-timestep accumulator with spiral-of-death clamping and interpolation alpha.
- `SlidingWindowCounter` exact sliding-window event counter driven by injectable `UTCClock`.
- WebAssembly (`wasm32-unknown-wasip1`) compile job in CI workflow.

### Fixed

- Removed dead fallback branch in `OneEuroFilter.process` to achieve 100.00% function and line coverage across all `SwiftCore` modules.

## [0.0.4] - 2026-12-13

### Fixed

- Import `WASILibc` when available in `SeededRandomNumberGenerator`, `SignalFilter`, and `BackoffSchedule` for WebAssembly (`wasm32-unknown-wasip1`) builds.

## [0.0.3] - 2026-12-13

### Added

- `TokenBucket` continuous-refill rate limiter driven by injectable `UTCClock`.
- `BackoffSchedule` exponential retry backoff with `.none`, `.full`, and `.equal` jitter via `SeededRandomNumberGenerator`.
- `ThrottleGate` (leading-edge) and `DebounceWindow` (trailing-edge) pure-Swift flow control primitives.

## [0.0.2] - 2026-12-13

### Added

- `LRUCache` with array-backed intrusive doubly-linked list, count and cost budgeting, optional TTL expiration via `UTCClock`, and `CacheStats` telemetry.
- `SignalFilter` suite: `LowPassFilter`, `HighPassFilter`, and adaptive `OneEuroFilter` (Casiez et al., CHI 2012).
- `RingBuffer` fixed-capacity O(1) circular buffer with `Double.mean()` helper.

## [0.0.1] - 2026-12-13

### Added

- `UTCDay`, `UTCClock`, `SystemUTCClock`, `FixedUTCClock`, and `DailyStreak` using branch-free integer civil-date algorithms and SplitMix64 high-avalanche daily seeds.
- `SeededRandomNumberGenerator` with `Codable` state, domain-separated `fork(domain:)`, unbiased rejection sampling, cached Box-Muller `nextGaussian()`, and `pick(from:)`.
- `StateDigest` with canonical little-endian FNV-1a, length-prefixed UTF-8/byte sequences, canonicalized `Double` sentinels, and 16-char `hexString`.
- `ShuffledBag` Fisher-Yates shuffler with anti-repeat refill boundary guard and validated `Codable` `Snapshot` save/restore.
- `VersionedEnvelope` with FNV-1a checksum verification, typed `EnvelopeError`, and chained forward `SchemaMigration` pipeline.
- L3 repository standards baseline, 100.00% line and function test coverage, hardened GitHub Actions workflows, OpenSSF Scorecard, and Google ClusterFuzzLite integration.
