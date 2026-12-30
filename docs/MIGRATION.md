<!-- SPDX-FileCopyrightText: 2026 Sebastien Rousseau -->
<!-- SPDX-License-Identifier: Apache-2.0 OR MIT -->

# Migration guide

## 0.0.5 to 0.0.6

No source change is needed.

`VersionedEnvelope.decode` now throws `EnvelopeError.corruptData` for JSON nested
deeper than 32 levels. A payload you save with deeper nesting has to be
flattened first.

## Requirement form

Write the dependency with an upper bound:

```swift
.package(url: "https://github.com/sebastienrousseau/SwiftCore.git", .upToNextMinor(from: "0.0.6"))
```

SwiftCore has a tag `v0.2.0` that holds the same code as 0.0.4. SwiftPM reads
`from: "0.0.x"` as "anything below 1.0.0", so it picks 0.2.0 and misses every
later 0.0.x. `.upToNextMinor` stops at 0.1.0. After the change, run
`swift package update SwiftCore` and check that `Package.resolved` names 0.0.5
or newer.
