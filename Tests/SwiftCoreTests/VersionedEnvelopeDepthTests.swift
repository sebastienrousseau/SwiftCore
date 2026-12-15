// SPDX-FileCopyrightText: 2026 Sebastien Rousseau
// SPDX-License-Identifier: Apache-2.0 OR MIT

import Foundation
import XCTest

@testable import SwiftCore

final class VersionedEnvelopeDepthTests: XCTestCase {
  func testRejectsDeeplyNestedJSONWithoutStackOverflow() {
    struct Payload: Codable { let value: Int }
    let nested = String(repeating: "[", count: 2_000) + String(repeating: "]", count: 2_000)
    let data = Data(nested.utf8)
    XCTAssertFalse(
      VersionedEnvelope.hasSafeJSONNestingDepth(
        data,
        maxDepth: VersionedEnvelope.maxJSONNestingDepth
      )
    )
    XCTAssertThrowsError(
      try VersionedEnvelope.decode(Payload.self, from: data, currentVersion: 1)
    ) { error in
      XCTAssertEqual(error as? EnvelopeError, .corruptData)
    }
  }

  func testIgnoresBracesInsideJSONStringsAndEscapes() {
    let text = #"{"msg":"[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[\\\"}"}"#
    XCTAssertTrue(
      VersionedEnvelope.hasSafeJSONNestingDepth(
        Data(text.utf8),
        maxDepth: VersionedEnvelope.maxJSONNestingDepth
      )
    )
  }
}
