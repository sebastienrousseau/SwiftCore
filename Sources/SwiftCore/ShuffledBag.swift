// SPDX-FileCopyrightText: 2026 Sebastien Rousseau
// SPDX-License-Identifier: Apache-2.0 OR MIT

/// Deterministic Fisher-Yates bag shuffler guaranteeing:
/// 1. Every element appears exactly once per cycle before refilling.
/// 2. When `items.count >= 2`, the first element of a new cycle never immediately
///    repeats the last element drawn from the previous cycle.
/// 3. Full mid-cycle persistence via `Snapshot` (`Codable`).
public struct ShuffledBag<Element: Sendable>: Sendable {
  /// The saved state of a bag, enough to resume its exact sequence.
  public struct Snapshot: Codable, Equatable, Sendable {
    /// Indices of the items not yet drawn in this cycle.
    public let remainingIndices: [Int]
    /// Index of the item drawn last, if any.
    public let lastIndex: Int?
    /// State of the bag's random generator.
    public let rngState: UInt64
  }

  private let items: [Element]
  private var remainingIndices: [Int] = []
  private var lastIndex: Int?
  private var rng: SeededRandomNumberGenerator

  /// Creates a bag that deals every item once per cycle, in an order fixed by `seed`.
  public init(items: [Element], seed: UInt64) {
    self.items = items
    self.rng = SeededRandomNumberGenerator(seed: seed)
  }

  /// Number of draws left before the next automatic refill.
  public var remainingCount: Int {
    remainingIndices.count
  }

  /// True when the bag has no items to draw.
  public var isEmpty: Bool {
    items.isEmpty
  }

  /// Peeks the next element without consuming it.
  public mutating func peek() -> Element? {
    guard !items.isEmpty else { return nil }
    if remainingIndices.isEmpty { refill() }
    return remainingIndices.last.map { items[$0] }
  }

  /// Draws and returns the next element, automatically refilling when exhausted.
  public mutating func next() -> Element? {
    guard !items.isEmpty else { return nil }
    if remainingIndices.isEmpty { refill() }
    guard let index = remainingIndices.popLast() else { return nil }
    lastIndex = index
    return items[index]
  }

  /// Resets the bag to an empty cycle with a new seed.
  public mutating func reset(seed: UInt64) {
    remainingIndices.removeAll(keepingCapacity: true)
    lastIndex = nil
    rng = SeededRandomNumberGenerator(seed: seed)
  }

  /// Captures the exact mid-cycle state for persistence.
  public func snapshot() -> Snapshot {
    Snapshot(remainingIndices: remainingIndices, lastIndex: lastIndex, rngState: rng.state)
  }

  /// Restores a previously captured snapshot if all indices remain valid.
  @discardableResult
  public mutating func restore(from snapshot: Snapshot) -> Bool {
    guard snapshot.remainingIndices.allSatisfy({ $0 >= 0 && $0 < items.count }) else {
      return false
    }
    if let last = snapshot.lastIndex, !(last >= 0 && last < items.count) {
      return false
    }
    remainingIndices = snapshot.remainingIndices
    lastIndex = snapshot.lastIndex
    rng = SeededRandomNumberGenerator(seed: snapshot.rngState)
    return true
  }

  private mutating func refill() {
    remainingIndices = Array(0..<items.count)
    if remainingIndices.count > 1 {
      for index in stride(from: remainingIndices.count - 1, through: 1, by: -1) {
        let swapIndex = rng.nextInt(in: 0...index)
        remainingIndices.swapAt(index, swapIndex)
      }
      // Prevent back-to-back repeats across refill boundaries (`popLast()` draws from end).
      if let previous = lastIndex, remainingIndices.last == previous {
        remainingIndices.swapAt(0, remainingIndices.count - 1)
      }
    }
  }
}
