// SPDX-FileCopyrightText: 2026 Sebastien Rousseau
// SPDX-License-Identifier: Apache-2.0 OR MIT

import Foundation

/// Cache hit/miss/eviction telemetry snapshot.
public struct CacheStats: Equatable, Sendable {
  /// Lookups that found a live entry.
  public internal(set) var hits = 0
  /// Lookups that found nothing.
  public internal(set) var misses = 0
  /// Entries removed to stay within the limits.
  public internal(set) var evictions = 0
  /// Entries removed because their time to live had passed.
  public internal(set) var expirations = 0

  /// Hits as a share of all lookups, from 0 to 1; 0 before the first lookup.
  public var hitRate: Double {
    let total = hits + misses
    return total == 0 ? 0 : Double(hits) / Double(total)
  }

  /// Sets every counter back to zero.
  public mutating func reset() {
    hits = 0
    misses = 0
    evictions = 0
    expirations = 0
  }
}

/// O(1) bounded LRU cache with cost budgeting, optional TTL expiration, and telemetry.
///
/// Uses an array-backed intrusive doubly-linked list to avoid per-node heap allocations
/// and eliminate retain cycles while remaining a pure `Sendable` value type.
public struct LRUCache<Key: Hashable & Sendable, Value: Sendable>: Sendable {
  private struct Node: Sendable {
    var key: Key
    var value: Value
    var cost: Int
    var expiresAt: Date?
    var prev: Int?
    var next: Int?
  }

  /// Largest number of entries kept.
  public let maxEntries: Int
  /// Largest total cost kept.
  public let maxCost: Int
  /// Sum of the costs of the entries held now.
  public private(set) var totalCost = 0
  /// Counters of hits, misses, evictions and expirations.
  public private(set) var stats = CacheStats()

  private let clock: any UTCClock
  private var indexByKey: [Key: Int] = [:]
  private var nodes: [Node?] = []
  private var freeList: [Int] = []
  private var head: Int?
  private var tail: Int?

  /// Creates an empty cache with the given limits.
  public init(
    maxEntries: Int = 128,
    maxCost: Int = Int.max,
    clock: any UTCClock = SystemUTCClock()
  ) {
    self.maxEntries = max(1, maxEntries)
    self.maxCost = max(1, maxCost)
    self.clock = clock
  }

  /// Current number of live entries stored in the cache.
  public var count: Int { indexByKey.count }

  /// True when the cache holds no entries.
  public var isEmpty: Bool { indexByKey.isEmpty }

  /// Looks up `key`, promoting it to most-recently-used if present and unexpired.
  public mutating func value(forKey key: Key) -> Value? {
    guard let idx = indexByKey[key], let node = nodes[idx] else {
      stats.misses += 1
      return nil
    }
    if let expiry = node.expiresAt, clock.now() >= expiry {
      removeNode(at: idx)
      stats.expirations += 1
      stats.misses += 1
      return nil
    }
    moveToFront(idx)
    stats.hits += 1
    return node.value
  }

  /// Inserts or replaces `value` for `key`, evicting least-recently-used entries as needed.
  public mutating func setValue(
    _ value: Value,
    forKey key: Key,
    cost: Int = 1,
    ttl: TimeInterval? = nil
  ) {
    let clampedCost = max(0, cost)
    let expiry = ttl.map { clock.now().addingTimeInterval(max(0, $0)) }

    if let existingIdx = indexByKey[key], var node = nodes[existingIdx] {
      totalCost -= node.cost
      node.value = value
      node.cost = clampedCost
      node.expiresAt = expiry
      nodes[existingIdx] = node
      totalCost += clampedCost
      moveToFront(existingIdx)
    } else {
      let node = Node(
        key: key, value: value, cost: clampedCost, expiresAt: expiry, prev: nil, next: head)
      let idx: Int
      if let reused = freeList.popLast() {
        idx = reused
        nodes[idx] = node
      } else {
        idx = nodes.count
        nodes.append(node)
      }
      if let oldHead = head {
        nodes[oldHead]?.prev = idx
      }
      head = idx
      if tail == nil { tail = idx }
      indexByKey[key] = idx
      totalCost += clampedCost
    }

    evictIfNeeded()
  }

  /// Removes `key` if present and returns its previous value.
  @discardableResult
  public mutating func removeValue(forKey key: Key) -> Value? {
    guard let idx = indexByKey[key], let node = nodes[idx] else { return nil }
    removeNode(at: idx)
    return node.value
  }

  /// Removes all entries whose TTL has elapsed.
  @discardableResult
  public mutating func purgeExpired() -> Int {
    let now = clock.now()
    var removed = 0
    var cursor = tail
    while let idx = cursor {
      guard let node = nodes[idx] else { break }
      let previous = node.prev
      if let expiry = node.expiresAt, now >= expiry {
        removeNode(at: idx)
        stats.expirations += 1
        removed += 1
      }
      cursor = previous
    }
    return removed
  }

  /// Clears all entries and resets cost tracking.
  public mutating func removeAll() {
    indexByKey.removeAll(keepingCapacity: true)
    nodes.removeAll(keepingCapacity: true)
    freeList.removeAll(keepingCapacity: true)
    head = nil
    tail = nil
    totalCost = 0
  }

  private mutating func moveToFront(_ idx: Int) {
    guard idx != head, let node = nodes[idx] else { return }
    if let prev = node.prev {
      nodes[prev]?.next = node.next
    }
    if let next = node.next {
      nodes[next]?.prev = node.prev
    }
    if idx == tail {
      tail = node.prev
    }
    nodes[idx]?.prev = nil
    nodes[idx]?.next = head
    if let oldHead = head {
      nodes[oldHead]?.prev = idx
    }
    head = idx
  }

  private mutating func removeNode(at idx: Int) {
    guard let node = nodes[idx] else { return }
    if let prev = node.prev {
      nodes[prev]?.next = node.next
    } else {
      head = node.next
    }
    if let next = node.next {
      nodes[next]?.prev = node.prev
    } else {
      tail = node.prev
    }
    indexByKey.removeValue(forKey: node.key)
    totalCost -= node.cost
    nodes[idx] = nil
    freeList.append(idx)
  }

  private mutating func evictIfNeeded() {
    while let victim = tail, indexByKey.count > maxEntries || totalCost > maxCost {
      removeNode(at: victim)
      stats.evictions += 1
    }
  }
}
