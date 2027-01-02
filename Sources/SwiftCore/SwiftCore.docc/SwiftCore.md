# ``SwiftCore``

Building blocks that give the same result on every platform.

## Overview

Every type is a value type without global state. Give it the same seed, clock and
input and it returns the same output on Apple platforms, Linux and WebAssembly.
``SeededRandomNumberGenerator`` and ``StateDigest`` are not cryptographic: do not
use them for secrets, passwords or signatures.

## Topics

### Time

- ``UTCDay``
- ``UTCClock``
- ``SystemUTCClock``
- ``FixedUTCClock``
- ``DailyStreak``
- ``FixedTimestepLoop``

### Randomness

- ``SeededRandomNumberGenerator``
- ``ShuffledBag``

### Integrity and storage

- ``StateDigest``
- ``VersionedEnvelope``
- ``SchemaMigration``
- ``EnvelopeError``

### Flow control

- ``TokenBucket``
- ``BackoffSchedule``
- ``BackoffJitter``
- ``ThrottleGate``
- ``DebounceWindow``
- ``SlidingWindowCounter``

### Collections and signals

- ``LRUCache``
- ``CacheStats``
- ``RingBuffer``
- ``LowPassFilter``
- ``HighPassFilter``
- ``OneEuroFilter``

### Text

- ``ScalarCursor``
- ``TranslationCatalog``
