<!-- SPDX-FileCopyrightText: 2026 Sebastien Rousseau -->
<!-- SPDX-License-Identifier: Apache-2.0 OR MIT -->

# ADR 0001: Adopt L3 Repository Standards

- **Status**: Accepted
- **Date**: 2026-12-13

## Context

SwiftCore is the shared foundation package for the `sebastienrousseau` Swift portfolio and targets L3 (Gold / Core Infrastructure) compliance as defined in `AGENTS.md` section 5.

## Decision

Standardize governance, verification, fuzzing, documentation, and supply-chain metadata:

- Declare `tier: L3` and `criticality: core` in `.compliance.yml`.
- Enforce 100.00% function and line coverage in CI.
- Run Google ClusterFuzzLite (`libFuzzer + ASan`) on PRs and scheduled batches.
- Maintain SHA-pinned workflows with `permissions: read-all` and `persist-credentials: false`.
