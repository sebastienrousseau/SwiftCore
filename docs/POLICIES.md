<!-- SPDX-FileCopyrightText: 2026 Sebastien Rousseau -->
<!-- SPDX-License-Identifier: Apache-2.0 OR MIT -->

# Policies

## Minimum Toolchain Policy

SwiftCore declares `swift-tools-version: 6.2` and targets iOS 17+, macOS 14+, tvOS 17+, watchOS 10+, Linux (`swift:6.2-noble`), and WebAssembly. Raising the Swift toolchain floor is a minor-or-major release decision recorded in an ADR under `docs/adr/`.

## Coverage and Fuzzing

Unit tests enforce **100.00% function and line coverage** in CI. Google ClusterFuzzLite runs `libFuzzer + AddressSanitizer` on PRs and on a daily batch schedule.
