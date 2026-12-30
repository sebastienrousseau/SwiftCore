// SPDX-FileCopyrightText: 2026 Sebastien Rousseau
// SPDX-License-Identifier: Apache-2.0 OR MIT

/// Domain-agnostic 2D geometry, interpolation, and aspect-fit helpers.
public enum Geometry2D: Sendable {
  /// Clamps `value` into `[lower, upper]`.
  @inlinable
  public static func clamp(_ value: Double, min lower: Double, max upper: Double) -> Double {
    Swift.min(upper, Swift.max(lower, value))
  }

  /// Linearly interpolates between `start` and `end` using clamped `t` in `[0, 1]`.
  @inlinable
  public static func lerp(from start: Double, to end: Double, t: Double) -> Double {
    let clampedT = clamp(t, min: 0.0, max: 1.0)
    return start + (end - start) * clampedT
  }

  /// Smooth Hermite interpolation between `edge0` and `edge1`.
  @inlinable
  public static func smoothstep(edge0: Double, edge1: Double, x: Double) -> Double {
    guard edge1 != edge0 else { return x < edge0 ? 0.0 : 1.0 }
    let t = clamp((x - edge0) / (edge1 - edge0), min: 0.0, max: 1.0)
    return t * t * (3.0 - 2.0 * t)
  }

  /// Scales `(contentWidth, contentHeight)` proportionally to fit within `(maxWidth, maxHeight)`.
  public static func aspectFitSize(
    contentWidth: Double,
    contentHeight: Double,
    maxWidth: Double,
    maxHeight: Double
  ) -> (width: Double, height: Double) {
    guard contentWidth > 0, contentHeight > 0, maxWidth > 0, maxHeight > 0 else {
      return (0, 0)
    }
    let scale = Swift.min(maxWidth / contentWidth, maxHeight / contentHeight)
    return (contentWidth * scale, contentHeight * scale)
  }

  /// Computes a centered aspect-fit rectangle inside `(x, y, maxW, maxH)`.
  public static func aspectFitRect(
    contentWidth: Double,
    contentHeight: Double,
    inX x: Double,
    y: Double,
    width maxW: Double,
    height maxH: Double
  ) -> (x: Double, y: Double, width: Double, height: Double) {
    let fitted = aspectFitSize(
      contentWidth: contentWidth,
      contentHeight: contentHeight,
      maxWidth: maxW,
      maxHeight: maxH
    )
    return (
      x + (maxW - fitted.width) * 0.5,
      y + (maxH - fitted.height) * 0.5,
      fitted.width,
      fitted.height
    )
  }

  /// Returns the squared Euclidean distance from point `(px, py)` to segment `AB`.
  public static func distanceSquaredPointToSegment(
    px: Double,
    py: Double,
    ax: Double,
    ay: Double,
    bx: Double,
    by: Double
  ) -> Double {
    let vx = bx - ax
    let vy = by - ay
    let lenSq = vx * vx + vy * vy
    guard lenSq > 0 else {
      let dx = px - ax
      let dy = py - ay
      return dx * dx + dy * dy
    }
    let t = clamp(((px - ax) * vx + (py - ay) * vy) / lenSq, min: 0.0, max: 1.0)
    let projX = ax + vx * t
    let projY = ay + vy * t
    let dx = px - projX
    let dy = py - projY
    return dx * dx + dy * dy
  }

  /// Returns `true` when segment `AB` intersects or touches the circle centered at `(cx, cy)`.
  public static func segmentIntersectsCircle(
    ax: Double,
    ay: Double,
    bx: Double,
    by: Double,
    cx: Double,
    cy: Double,
    radius: Double
  ) -> Bool {
    guard radius >= 0 else { return false }
    return distanceSquaredPointToSegment(px: cx, py: cy, ax: ax, ay: ay, bx: bx, by: by) <= radius * radius
  }
}
