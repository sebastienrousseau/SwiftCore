// SPDX-FileCopyrightText: 2026 Sebastien Rousseau
// SPDX-License-Identifier: Apache-2.0 OR MIT

/// Immutable line-based `key = value` translation table with `#` comment support
/// and `{}` placeholder formatting.
///
/// Pure Swift with no `Foundation` dependency, producing identical results across
/// Apple platforms, Linux, and WebAssembly.
public struct TranslationCatalog: Equatable, Sendable {
  private let entries: [String: String]

  /// Creates a catalog from an explicit dictionary of `key -> translation` entries.
  public init(entries: [String: String] = [:]) {
    self.entries = entries
  }

  /// Parses a line-based `key = value` catalog, ignoring blank lines, `#` comments,
  /// and lines without the `" = "` separator.
  public init(parsing text: String) {
    var parsed: [String: String] = [:]
    for rawLine in text.split(whereSeparator: \.isNewline) {
      let line = Self.trimWhitespace(rawLine)
      if line.isEmpty || line.first == "#" { continue }
      guard let separator = Self.findSeparator(in: line) else { continue }
      let key = String(line[..<separator.lowerBound])
      let value = String(line[separator.upperBound...])
      parsed[key] = value
    }
    self.entries = parsed
  }

  /// Number of entries in the catalog.
  public var count: Int { entries.count }

  /// Whether the catalog holds no entries.
  public var isEmpty: Bool { entries.isEmpty }

  /// Returns the translation for `key`, or `key` itself when absent.
  public func translate(_ key: String) -> String {
    entries[key] ?? key
  }

  /// Translates `key` and replaces every `{}` placeholder with `replacement`.
  public func format(_ key: String, substituting replacement: String) -> String {
    let template = translate(key)
    var output = ""
    var index = template.startIndex
    while index < template.endIndex {
      let next = template.index(after: index)
      if template[index] == "{", next < template.endIndex, template[next] == "}" {
        output.append(replacement)
        index = template.index(after: next)
      } else {
        output.append(template[index])
        index = next
      }
    }
    return output
  }

  private static func trimWhitespace(_ text: Substring) -> Substring {
    var start = text.startIndex
    var end = text.endIndex
    while start < end && (text[start] == " " || text[start] == "\t") {
      start = text.index(after: start)
    }
    while end > start {
      let previous = text.index(before: end)
      if text[previous] == " " || text[previous] == "\t" {
        end = previous
      } else {
        break
      }
    }
    return text[start..<end]
  }

  private static func findSeparator(in line: Substring) -> Range<Substring.Index>? {
    var index = line.startIndex
    while index < line.endIndex {
      if line[index...].hasPrefix(" = ") {
        let end = line.index(index, offsetBy: 3)
        return index..<end
      }
      index = line.index(after: index)
    }
    return nil
  }
}
