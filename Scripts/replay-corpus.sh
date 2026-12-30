#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Sebastien Rousseau
# SPDX-License-Identifier: Apache-2.0 OR MIT
#
# Runs every input in fuzz/corpus through the fuzz target once, under
# AddressSanitizer. It needs the Swift compiler only, not a fuzzer, so an
# input that once found a bug keeps failing in every build until it is fixed.
set -euo pipefail
cd "$(dirname "$0")/.."

work="$PWD/.build/fuzz"
mkdir -p "$work"
swiftc -O -sanitize=address \
  Sources/SwiftCore/*.swift fuzz/fuzz_target.swift fuzz/main.swift \
  -o "$work/replay"
"$work/replay" fuzz/corpus/*
