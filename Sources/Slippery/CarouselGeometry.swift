import CoreGraphics

/// Horizontal geometry for one row of equally sized items. Coordinates are in points.
struct CarouselGeometry: Equatable {
  let width: CGFloat
  let itemWidth: CGFloat
  let spacing: CGFloat
  let focus: SlipperyFlowLayout.Focus

  var stride: CGFloat { itemWidth + spacing }

  var anchor: CGFloat {
    switch focus {
    case .centered, .cropped: return width / 2
    case .leading(let position): return CGFloat(position.rawValue - 1) * stride + itemWidth / 2
    }
  }

  var leadingInset: CGFloat {
    let centered = anchor - itemWidth / 2
    return focus == .cropped ? centered - stride : centered
  }

  var trailingInset: CGFloat {
    width - anchor - itemWidth / 2 - (focus == .cropped ? stride : 0)
  }

  func offset(for index: Int) -> CGFloat {
    CGFloat(index) * stride + itemWidth / 2 - anchor
  }

  func nearestIndex(to offset: CGFloat) -> Int {
    guard stride > 0, offset.isFinite else { return 0 }
    return Int(((offset + anchor - itemWidth / 2) / stride).rounded())
  }

  func progress(center: CGFloat, offset: CGFloat) -> CGFloat {
    guard stride > 0 else { return 0 }
    return min(1, abs(center - offset - anchor) / stride)
  }

  func validIndex(_ index: Int, count: Int) -> Int {
    let edge = focus == .cropped && count >= 3 ? 1 : 0
    return max(edge, min(index, count - 1 - edge))
  }

  func target(proposed: CGFloat, current: CGFloat, velocity: CGFloat, count: Int) -> CGFloat {
    guard count > 0, stride > 0 else { return proposed }
    var index = nearestIndex(to: proposed)
    let delta = offset(for: index) - current
    if velocity > 0 && delta < 0 { index += 1 }
    if velocity < 0 && delta > 0 { index -= 1 }
    return offset(for: validIndex(index, count: count))
  }
}
