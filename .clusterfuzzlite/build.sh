#!/bin/bash -eu
# SPDX-FileCopyrightText: 2026 Sebastien Rousseau
# SPDX-License-Identifier: Apache-2.0 OR MIT
cd "$SRC/SwiftCore"
swiftc -O -parse-as-library -sanitize=fuzzer,address -static-stdlib \
  Sources/SwiftCore/*.swift .clusterfuzzlite/fuzz_target.swift \
  -o "$OUT/fuzz_target"
