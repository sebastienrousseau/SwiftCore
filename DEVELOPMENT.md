<!-- SPDX-FileCopyrightText: 2026 Sebastien Rousseau -->
<!-- SPDX-License-Identifier: Apache-2.0 OR MIT -->

# Development

## Prerequisites

- Swift 6.2 or newer (Apple platforms or Linux `swift:6.2-noble` container)
- Optional: `swiftlint`, `swift-format`, `markdownlint-cli2`, `actionlint`

## Common Commands

- Build: `swift build`
- Test with coverage: `swift test --enable-code-coverage`
- Makefile tasks: `make help`
- Containerized run (Podman): `podman run --rm -v "$PWD":/src:Z -w /src docker.io/library/swift:6.2-noble swift test --enable-code-coverage`

## CI Gates

- `.github/workflows/ci.yml`: Linux (`ubuntu-24.04`) and macOS build, test, and coverage gate (100% lines and functions).
- `.github/workflows/scorecard.yml`: OpenSSF Scorecard analysis.
- `.github/workflows/docs-and-hygiene.yml`: em-dash check and `actionlint`.
- `.github/workflows/cflite_pr.yml` and `cflite_batch.yml`: Google ClusterFuzzLite (`libFuzzer + ASan`).
- `.github/workflows/release.yml`: checksums, dependency SBOM, and build provenance.
