<!-- SPDX-FileCopyrightText: 2026 Sebastien Rousseau -->
<!-- SPDX-License-Identifier: Apache-2.0 OR MIT -->

# Ecosystem Comparison

| Capability | SwiftCore | Foundation / Stdlib alone |
| :--- | :---: | :---: |
| Allocation-free UTC civil dates (no `Calendar`) | Yes | No |
| Cross-platform deterministic SplitMix64 + `fork(domain:)` | Yes | No |
| Canonical FNV-1a digest with `-0.0`/`NaN`/`Inf` handling | Yes | No |
| Anti-repeat Fisher-Yates bag with `Codable` snapshot | Yes | No |
| Checksummed forward-migrating `Codable` envelope | Yes | No |
