<!-- SPDX-License-Identifier: Apache-2.0 OR MIT -->

<p align="center">
  <img src="https://cloudcdn.pro/swiftcore/v1/logos/swiftcore.svg" alt="SwiftCore logo" width="128" />
</p>

<h1 align="center">SwiftCore</h1>

<p align="center">
  Zero-dependency, pure-Swift core primitives for deterministic daily clocks, PRNGs, state digests, shuffled bags, and integrity-checked versioned persistence.
</p>

<p align="center">
  <a href="https://github.com/sebastienrousseau/SwiftCore/actions"><img src="https://img.shields.io/github/actions/workflow/status/sebastienrousseau/SwiftCore/ci.yml?style=for-the-badge&logo=github" alt="Build" height="28" /></a>
  <a href="https://swift.org/package-manager/"><img src="https://img.shields.io/badge/SwiftPM-compatible-fc8d62?style=for-the-badge&logo=swift" alt="SwiftPM" height="28" /></a>
  <a href="https://scorecard.dev/viewer/?uri=github.com/sebastienrousseau/SwiftCore"><img src="https://img.shields.io/ossf-scorecard/github.com/sebastienrousseau/SwiftCore?style=for-the-badge&label=OpenSSF%20Scorecard&logo=openssf" alt="OpenSSF Scorecard" height="28" /></a>
  <a href="https://www.bestpractices.dev/projects/18112"><img src="https://www.bestpractices.dev/projects/18112/badge" alt="OpenSSF Best Practices" height="28" /></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-Apache--2.0%20OR%20MIT-blue.svg?style=for-the-badge" alt="License: Apache-2.0 OR MIT" height="28" /></a>
  <a href="https://github.com/sebastienrousseau/SwiftCore/blob/main/docs/POLICIES.md"><img src="https://img.shields.io/badge/Swift-6.2%2B-93450a.svg?style=for-the-badge&logo=swift" alt="Swift 6.2+" height="28" /></a>
</p>

<p align="center">
  <img src="https://cloudcdn.pro/swiftcore/v1/images/demo-0.0.6.gif" alt="Terminal showing the Quick Start program of SwiftCore and its output" width="100%" />
</p>

---

## Contents

**Getting started**

- [Install](#install): add SwiftCore with Swift Package Manager
- [Requirements](#requirements): toolchain floor, platforms
- [Quick Start](#quick-start): deterministic daily seeds, digests, and envelopes

**The SwiftCore ecosystem**

- [The SwiftCore ecosystem](#the-swiftcore-ecosystem): shared across the Swift portfolio

**Library reference**

- [Capabilities at a glance](#capabilities-at-a-glance): the current surface by theme
- [Ecosystem comparison](#ecosystem-comparison): short matrix; full table at [`docs/COMPARISON.md`](docs/COMPARISON.md)
- [Benchmarks](#benchmarks): headline numbers; full table at [`docs/BENCHMARKS.md`](docs/BENCHMARKS.md)
- [Features](#features): module-level capability list
- [Configuration](#configuration): core options
- [Examples](#examples): runnable usage snippets

**Operational**

- [When not to use SwiftCore](#when-not-to-use-swiftcore): limitations
- [Development](#development): make targets, fuzzing, CI
- [Security](#security): guarantees and compliance
- [Documentation](#documentation): all reference docs
- [Stability guarantees](#stability-guarantees): SemVer axis, minimum toolchain discipline
- [License](#license)

---

## Install

### As a Swift package

```swift
dependencies: [
  .package(url: "https://github.com/sebastienrousseau/SwiftCore.git", .upToNextMinor(from: "0.0.6")),
]
```

Then add `.product(name: "SwiftCore", package: "SwiftCore")` to your target. In
Xcode, use **File > Add Package Dependencies** with the same URL.

---

## Requirements

- Swift **6.2** or newer (`swift-tools-version: 6.2`)
- Apple platforms: iOS 17+, macOS 14+, tvOS 17+, watchOS 10+
- Linux (`swift:6.2-noble`) and WebAssembly (wasm32)

### Minimum toolchain policy

| Toolchain | Minimum | Tested in CI | Raised by |
| :--- | :--- | :--- | :--- |
| Swift | 6.2 (`swift-tools-version`) | 6.2 and 6.4 on Linux, the current Xcode on macOS | A release that says so under **Changed** |
| Platforms | iOS 17, macOS 14, tvOS 17, watchOS 10, Linux and WebAssembly | macOS and Linux run the tests | A release that says so under **Changed** |
| Python (checks only) | 3.10 | The runner's own version | Never affects users of the package |

---

## Quick Start

```swift
import SwiftCore

let today = UTCDay(date: .now)
var rng = SeededRandomNumberGenerator(seed: today.seed())
let audioRng = rng.fork(domain: 0x01)

var bag = ShuffledBag(items: ["alpha", "beta", "gamma"], seed: audioRng.state)
let pick = bag.next()

var digest = StateDigest()
digest.append(today.yyyymmdd)
digest.append(pick ?? "")
print(digest.hexString)
```

All primitives are deterministic `Sendable` value types producing identical output across Apple platforms, Linux, and WebAssembly.

---

## The SwiftCore ecosystem

The Swift packages under PumkinRaidApp build on each other and share one
[implementation plan](https://github.com/sebastienrousseau/PumkinRaidApp/blob/main/docs/IMPLEMENTATION-PLAN.md).

| Component | Purpose | Use case |
| :--- | :--- | :--- |
| [SwiftCore](https://github.com/sebastienrousseau/SwiftCore) | Clocks, random generators, digests, versioned storage | Anything that must give the same result twice |
| [SwiftCoreGames](https://github.com/sebastienrousseau/SwiftCoreGames) | Deterministic game rules without a renderer | Arcade games, replays, simulation servers |
| [SwiftCoreWave](https://github.com/sebastienrousseau/SwiftCoreWave) | WAV and PCM audio, waveforms, level meters | Players, editors, meters |
| [PumkinRaidApp](https://github.com/sebastienrousseau/PumkinRaidApp) | The game built on all three | iOS, macOS, tvOS, Linux, browser |

---

## Capabilities at a glance

| Area | Capability | Status |
| :--- | :--- | :--- |
| Time | `UTCDay`, `UTCClock`, `DailyStreak` (zero `Calendar` allocs) | Stable |
| Randomness | SplitMix64, `fork(domain:)`, unbiased `nextInt`, Box-Muller | Stable |
| Integrity | Canonical FNV-1a `StateDigest` with IEEE-754 sentinels | Stable |
| Pacing | Anti-repeat Fisher-Yates `ShuffledBag` + `Snapshot` | Stable |
| Persistence | Checksummed forward-migrating `VersionedEnvelope` | Stable |

---

## Ecosystem comparison

| Project | Allocation-free UTC dates | Forkable PRNG | Checksummed migrations |
| :--- | :---: | :---: | :---: |
| **SwiftCore** | Yes | Yes | Yes |

See [`docs/COMPARISON.md`](docs/COMPARISON.md) for the complete matrix.

---

## Benchmarks

| Scenario | Result | Environment |
| :--- | ---: | :--- |
| Full test suite (7 suites, 10,000+ PRNG draws) | 0.104 s | `swift:6.2-noble` Linux x86_64 |

See [`docs/BENCHMARKS.md`](docs/BENCHMARKS.md) for full results.

---

## Features

- Branch-free Howard Hinnant integer civil-date algorithms (`UTCDay`).
- SplitMix64 PRNG with `Codable` state, domain forking, rejection-sampled `nextInt(in:)`, and cached Box-Muller `nextGaussian()`.
- Length-prefixed FNV-1a `StateDigest` avoiding boundary collisions and handling `-0.0`, `NaN`, and infinities deterministically.
- `ShuffledBag` guaranteeing every item appears once per cycle with no back-to-back repeats across refills.
- `VersionedEnvelope` verifying FNV-1a checksums and chaining `SchemaMigration` steps forward.

---

## Configuration

No global mutable configuration is required. All algorithms accept explicit seeds, salts, scales, and schema versions.

---

## Examples

See `Tests/SwiftCoreTests/SwiftCoreTests.swift` for complete tested usage of every public type.

---

## When not to use SwiftCore

- Do not use `SeededRandomNumberGenerator` or `StateDigest` (FNV-1a) for cryptographic security, passwords, or TLS.
- Do not use `UTCDay` for local civil time-zone scheduling with DST rules; use `Foundation.Calendar` for local wall-clock events.

---

## Development

```bash
make help
make check
```

`make check` runs what CI runs, including the 100% coverage floor and the API
comparison with the last release; [DEVELOPMENT.md](DEVELOPMENT.md) says what it
needs.

---

## Security

`VersionedEnvelope` reads files that may have been changed by someone else. It is
fuzzed, and an input that crashes it is a vulnerability. Report one as
[`SECURITY.md`](SECURITY.md) says.

Commits and tags are signed with the key in [`KEYS.asc`](KEYS.asc);
[VERIFYING.md](docs/VERIFYING.md) shows how to check them. Each release carries
checksums, an SPDX bill of materials and build provenance. Actions are pinned to
commits, and ClusterFuzzLite runs every day.

---

## Documentation

- [Architecture](docs/ARCHITECTURE.md)
- [Migration guide](docs/MIGRATION.md)
- [Policies](docs/POLICIES.md): toolchain, API, coverage, packaging
- [Architecture decisions](docs/adr/)
- [Verifying releases](docs/VERIFYING.md)
- [Development](DEVELOPMENT.md) and [contributing](CONTRIBUTING.md)
- [Changelog](CHANGELOG.md)
- [Implementation plan](docs/IMPLEMENTATION-PLAN.md), shared with PumkinRaidApp

`make docs` builds the API reference with DocC.

---

## Stability guarantees

SwiftCore follows Semantic Versioning. Any change to deterministic outputs (daily seed derivation, PRNG sequence, digest output, or envelope wire format) is treated as a breaking change even when API signatures remain identical. A release that breaks the API says so in [MIGRATION.md](docs/MIGRATION.md), and CI compares each change with the last release.

---

## License

Copyright © 2026 <a href="https://sebastienrousseau.com/" rel="author">Sebastien Rousseau</a>. All rights reserved.

Licensed under the [Apache License, Version 2.0](LICENSE-APACHE) or the
[MIT License](LICENSE-MIT), at your option.
