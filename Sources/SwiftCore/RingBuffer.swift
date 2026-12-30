// SPDX-FileCopyrightText: 2026 Sebastien Rousseau
// SPDX-License-Identifier: Apache-2.0 OR MIT

/// O(1) fixed-capacity circular buffer with zero element shifting.
///
/// Ideal for rolling frame-time telemetry, audio sample windows, and recent-history logs.
public struct RingBuffer<Element: Sendable>: Sendable {
  /// Number of elements the buffer can hold.
  public let capacity: Int
  /// Number of elements held now.
  public private(set) var count = 0

  private var storage: [Element?]
  private var head = 0

  /// Creates an empty buffer that holds up to `capacity` elements.
  public init(capacity: Int) {
    let cap = max(1, capacity)
    self.capacity = cap
    self.storage = [Element?](repeating: nil, count: cap)
  }

  /// Whether the buffer holds no elements.
  public var isEmpty: Bool { count == 0 }
  /// Whether adding an element will overwrite the oldest one.
  public var isFull: Bool { count == capacity }

  /// Most recently pushed element, or `nil` when empty.
  public var latest: Element? {
    guard count > 0 else { return nil }
    let idx = (head + count - 1) % capacity
    return storage[idx]
  }

  /// Appends `element`, overwriting the oldest entry when at capacity.
  public mutating func push(_ element: Element) {
    if count < capacity {
      let writeIdx = (head + count) % capacity
      storage[writeIdx] = element
      count += 1
    } else {
      storage[head] = element
      head = (head + 1) % capacity
    }
  }

  /// Removes and returns the oldest element, or `nil` when empty.
  @discardableResult
  public mutating func popFirst() -> Element? {
    guard count > 0 else { return nil }
    let element = storage[head]
    storage[head] = nil
    head = (head + 1) % capacity
    count -= 1
    return element
  }

  /// Returns all elements in oldest-to-newest order.
  public func snapshot() -> [Element] {
    var result: [Element] = []
    result.reserveCapacity(count)
    for offset in 0..<count {
      if let item = storage[(head + offset) % capacity] {
        result.append(item)
      }
    }
    return result
  }

  /// Removes all elements while keeping allocated capacity.
  public mutating func removeAll() {
    for index in 0..<capacity {
      storage[index] = nil
    }
    head = 0
    count = 0
  }
}

extension RingBuffer where Element == Double {
  /// Arithmetic mean of buffered values, or `0` when empty.
  public func mean() -> Double {
    guard count > 0 else { return 0 }
    return snapshot().reduce(0, +) / Double(count)
  }
}
