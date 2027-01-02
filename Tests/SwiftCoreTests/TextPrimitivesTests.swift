// SPDX-FileCopyrightText: 2026 Sebastien Rousseau
// SPDX-License-Identifier: Apache-2.0 OR MIT

import XCTest

@testable import SwiftCore

final class TextPrimitivesTests: XCTestCase {
  func testScalarCursorMapsASCIIBMPAndSurrogatePairs() {
    let text = "1÷3🧮+2"
    XCTAssertEqual(ScalarCursor.utf16Offset(forScalarOffset: -5, in: text), 0)
    XCTAssertEqual(ScalarCursor.utf16Offset(forScalarOffset: 0, in: text), 0)
    XCTAssertEqual(ScalarCursor.utf16Offset(forScalarOffset: 3, in: text), 3)
    XCTAssertEqual(ScalarCursor.utf16Offset(forScalarOffset: 4, in: text), 5)
    XCTAssertEqual(ScalarCursor.utf16Offset(forScalarOffset: 99, in: text), 7)

    XCTAssertEqual(ScalarCursor.scalarOffset(forUTF16Offset: -1, in: text), 0)
    XCTAssertEqual(ScalarCursor.scalarOffset(forUTF16Offset: 3, in: text), 3)
    // Mid-surrogate UTF-16 offset (4) rounds down to start of scalar (3).
    XCTAssertEqual(ScalarCursor.scalarOffset(forUTF16Offset: 4, in: text), 3)
    XCTAssertEqual(ScalarCursor.scalarOffset(forUTF16Offset: 5, in: text), 4)
    XCTAssertEqual(ScalarCursor.scalarOffset(forUTF16Offset: 99, in: text), 6)
  }

  func testScalarCursorDetectsInsertionsAndRejectsNonInsertions() {
    let inserted = ScalarCursor.insertedSlice(
      from: "2×(3+4)",
      to: "20×(3+4)",
      cursorScalarOffset: 2
    )
    XCTAssertEqual(inserted?.offset, 1)
    XCTAssertEqual(inserted?.text, "0")

    let appended = ScalarCursor.insertedSlice(from: "1+2", to: "1+2+3", cursorScalarOffset: 5)
    XCTAssertEqual(appended?.offset, 3)
    XCTAssertEqual(appended?.text, "+3")

    XCTAssertNil(ScalarCursor.insertedSlice(from: "123", to: "12", cursorScalarOffset: 2))
    XCTAssertNil(ScalarCursor.insertedSlice(from: "123", to: "9999", cursorScalarOffset: 4))
  }

  func testTranslationCatalogParsesTranslatesAndFormats() {
    let source =
      "# Comment line\n\n  Calculator = Calculatrice  \n"
      + "“{}” does not fit here. = « {} » n’a pas sa place ici.\n"
      + "malformed line without separator\n"
    let catalog = TranslationCatalog(parsing: source)
    XCTAssertFalse(catalog.isEmpty)
    XCTAssertEqual(catalog.count, 2)
    XCTAssertEqual(catalog.translate("Calculator"), "Calculatrice")
    XCTAssertEqual(catalog.translate("Unknown"), "Unknown")
    XCTAssertEqual(
      catalog.format("“{}” does not fit here.", substituting: "@"),
      "« @ » n’a pas sa place ici."
    )
    XCTAssertEqual(
      catalog.format("Plain {unclosed", substituting: "!"),
      "Plain {unclosed"
    )

    let empty = TranslationCatalog()
    XCTAssertTrue(empty.isEmpty)
    XCTAssertEqual(empty.count, 0)
  }
}
