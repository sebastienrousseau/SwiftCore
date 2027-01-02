// SPDX-FileCopyrightText: 2026 Sebastien Rousseau
// SPDX-License-Identifier: Apache-2.0 OR MIT

/// Deterministic conversion between UTF-16 code-unit offsets and Unicode scalar offsets.
///
/// Useful when bridging AppKit, UIKit, or LSP `NSRange` UTF-16 positions to
/// Unicode-scalar-indexed buffers such as Rust `Vec<char>` or Swift `UnicodeScalarView`.
public enum ScalarCursor: Sendable {
  /// Returns the UTF-16 code-unit offset corresponding to `scalarOffset` in `text`.
  ///
  /// Out-of-bounds offsets are clamped to `0...text.unicodeScalars.count`.
  public static func utf16Offset(forScalarOffset scalarOffset: Int, in text: String) -> Int {
    let clamped = max(0, min(scalarOffset, text.unicodeScalars.count))
    let index = text.unicodeScalars.index(text.unicodeScalars.startIndex, offsetBy: clamped)
    return text.utf16.distance(from: text.utf16.startIndex, to: index)
  }

  /// Returns the Unicode scalar offset corresponding to `utf16Offset` in `text`.
  ///
  /// Out-of-bounds offsets are clamped to `0...text.utf16.count`. An offset that lands
  /// inside a UTF-16 surrogate pair rounds down to the start of that scalar.
  public static func scalarOffset(forUTF16Offset utf16Offset: Int, in text: String) -> Int {
    let clamped = max(0, min(utf16Offset, text.utf16.count))
    let target = text.utf16.index(text.utf16.startIndex, offsetBy: clamped)
    var count = 0
    var cursor = text.unicodeScalars.startIndex
    while cursor < target {
      let next = text.unicodeScalars.index(after: cursor)
      if next > target {
        break
      }
      count += 1
      cursor = next
    }
    return count
  }

  /// Detects a single contiguous insertion between `previous` and `current` ending at `cursorScalarOffset`.
  ///
  /// Returns the scalar insertion offset and inserted text when `current` differs from `previous`
  /// only by an insertion; otherwise returns `nil`.
  public static func insertedSlice(
    from previous: String,
    to current: String,
    cursorScalarOffset: Int
  ) -> (offset: Int, text: String)? {
    let previousScalars = Array(previous.unicodeScalars)
    let currentScalars = Array(current.unicodeScalars)
    guard currentScalars.count > previousScalars.count else { return nil }

    let delta = currentScalars.count - previousScalars.count
    let start = max(0, min(cursorScalarOffset - delta, previousScalars.count))
    let prefixMatches = previousScalars.prefix(start).elementsEqual(currentScalars.prefix(start))
    let suffixCount = previousScalars.count - start
    let suffixMatches = previousScalars.suffix(suffixCount).elementsEqual(
      currentScalars.suffix(suffixCount)
    )
    guard prefixMatches && suffixMatches else { return nil }

    let slice = currentScalars[start..<(start + delta)]
    return (start, String(String.UnicodeScalarView(slice)))
  }
}
