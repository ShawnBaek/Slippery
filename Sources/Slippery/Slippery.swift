// Created by BaekSungwook on 1/28/18.

import UIKit

/// A horizontal, single-section layout with one row of equal-sized cells.
@MainActor
public class SlipperyFlowLayout: UICollectionViewFlowLayout {
  public enum Focus: Equatable, Sendable {
    /// Any item can stop at the center of the collection view.
    case centered
    /// Keep the first and last cells partially visible at the edges.
    case cropped
    /// Place the focus at a specific slot, counted from the leading edge.
    case leading(Position)
  }

  public enum Position: Int, Sendable {
    case first = 1
    case second, third, fourth, fifth
  }

  public private(set) var focus: Focus = .centered
  private var previousGeometry: CarouselGeometry?
  private var legacyLeading = false
  private var hasEnoughItemsToCrop = false

  /// A reusable pair of visual settings. Assign a new value to update both together.
  public struct Effects: Equatable, Sendable {
    public let minimumScale: CGFloat
    public let minimumOpacity: CGFloat

    public init(minimumScale: CGFloat = 0.5, minimumOpacity: CGFloat = 0.5) {
      self.minimumScale = min(1, max(0, minimumScale))
      self.minimumOpacity = min(1, max(0, minimumOpacity))
    }

    /// Keep snapping and focus tracking without changing the appearance of the cells.
    public static let none = Effects(minimumScale: 1, minimumOpacity: 1)
  }

  public var effects = Effects() {
    didSet { if effects != oldValue { invalidateLayout() } }
  }

  /// The scale one or more items away from the focus. The default is 0.5.
  public var minimumScale: CGFloat {
    get { effects.minimumScale }
    set { effects = Effects(minimumScale: newValue, minimumOpacity: minimumOpacity) }
  }

  /// The opacity one or more items away from the focus. The default is 0.5.
  public var minimumOpacity: CGFloat {
    get { effects.minimumOpacity }
    set { effects = Effects(minimumScale: minimumScale, minimumOpacity: newValue) }
  }

  /// Creates a horizontal layout. The collection view keeps its own deceleration rate.
  public convenience init(
    itemSize: CGSize,
    minimumLineSpacing: CGFloat = 0,
    focus: Focus = .centered,
    effects: Effects = Effects()
  ) {
    self.init()
    scrollDirection = .horizontal
    self.focus = focus
    self.effects = effects
    self.itemSize = itemSize
    self.minimumLineSpacing = minimumLineSpacing
  }

  /// Install after the collection view has its final height, using a cell that fits one row.
  @discardableResult
  public static func install(
    on collectionView: UICollectionView,
    itemSize: CGSize,
    spacing: CGFloat = 0,
    focus: Focus = .centered,
    effects: Effects = Effects()
  ) -> SlipperyFlowLayout {
    let layout = SlipperyFlowLayout(
      itemSize: itemSize, minimumLineSpacing: spacing, focus: focus, effects: effects)
    collectionView.decelerationRate = .fast
    collectionView.collectionViewLayout = layout
    layout.synchronizeGeometry()
    return layout
  }

  private var itemCount: Int {
    guard let collectionView, collectionView.numberOfSections > 0 else { return 0 }
    return collectionView.numberOfItems(inSection: 0)
  }

  private var geometry: CarouselGeometry {
    CarouselGeometry(
      width: collectionView?.bounds.width ?? 0,
      itemWidth: itemSize.width, spacing: minimumLineSpacing,
      focus: focus == .cropped && !hasEnoughItemsToCrop ? .centered : focus
    )
  }

  /// Index of the item nearest the focus, including during a drag. Empty views return nil.
  public var focusedItemIndex: Int? {
    guard let collectionView else { return nil }
    let count = itemCount
    guard count > 0 else { return nil }
    return min(count - 1, max(0, geometry.nearestIndex(to: collectionView.contentOffset.x)))
  }

  /// Ideal content offset for a zero-based item index.
  public func contentOffset(forItemAt index: Int) -> CGPoint {
    CGPoint(x: geometry.offset(for: index), y: collectionView?.contentOffset.y ?? 0)
  }

  /// Scroll to a valid item. In cropped mode the outer cells stay at the edges.
  public func scrollToItem(at index: Int, animated: Bool = true) {
    guard let collectionView else { return }
    collectionView.layoutIfNeeded()
    let count = itemCount
    guard (0..<count).contains(index) else { return }
    let target = geometry.validIndex(index, count: count)
    collectionView.setContentOffset(contentOffset(forItemAt: target), animated: animated)
  }

  public override func prepare() {
    super.prepare()
    if focus == .cropped { hasEnoughItemsToCrop = itemCount >= 3 }
    synchronizeGeometry()
  }

  public override func invalidateLayout(with context: UICollectionViewLayoutInvalidationContext) {
    super.invalidateLayout(with: context)
    synchronizeGeometry()
  }

  private func synchronizeGeometry() {
    guard let view = collectionView else { return }
    let next = geometry
    guard next.width > 0, next.itemWidth > 0, next.stride > 0, next != previousGeometry else {
      return
    }
    let previous = previousGeometry
    // Setting the insets may synchronously invalidate the layout again.
    previousGeometry = next
    var index = previous?.nearestIndex(to: view.contentOffset.x) ?? 0
    if next.focus == .cropped { index = next.validIndex(index, count: itemCount) }
    if previous?.focus == .cropped && next.focus != .cropped { index = 0 }
    var insets = view.contentInset
    insets.left = legacyLeading ? 0 : next.leadingInset
    insets.right = legacyLeading ? 0 : next.trailingInset
    view.contentInset = insets
    initialOffset = legacyLeading ? next.anchor : (focus == .cropped ? next.stride : 0)
    let x = legacyLeading && previous == nil ? next.anchor : next.offset(for: index)
    view.contentOffset = CGPoint(x: x, y: view.contentOffset.y)
  }

  public override func targetContentOffset(
    forProposedContentOffset proposed: CGPoint, withScrollingVelocity velocity: CGPoint
  ) -> CGPoint {
    guard let collectionView else { return proposed }
    let x = geometry.target(
      proposed: proposed.x, current: collectionView.contentOffset.x, velocity: velocity.x,
      count: itemCount
    )
    return CGPoint(x: x, y: proposed.y)
  }

  public override func shouldInvalidateLayout(forBoundsChange newBounds: CGRect) -> Bool { true }

  public override func layoutAttributesForElements(in rect: CGRect)
    -> [UICollectionViewLayoutAttributes]?
  {
    super.layoutAttributesForElements(in: rect)?.map { styledAttributes($0) }
  }

  public override func layoutAttributesForItem(at indexPath: IndexPath)
    -> UICollectionViewLayoutAttributes?
  {
    super.layoutAttributesForItem(at: indexPath).map { styledAttributes($0) }
  }

  private func styledAttributes(_ source: UICollectionViewLayoutAttributes)
    -> UICollectionViewLayoutAttributes
  {
    guard source.representedElementCategory == .cell, let collectionView,
      let attributes = source.copy() as? UICollectionViewLayoutAttributes
    else { return source }
    let progress = geometry.progress(
      center: source.center.x, offset: collectionView.contentOffset.x)
    let scale = 1 + progress * (minimumScale - 1)
    attributes.transform3D = CATransform3DMakeScale(scale, scale, 1)
    attributes.alpha = 1 + progress * (minimumOpacity - 1)
    return attributes
  }

  // Used by existing clients that calculate their own page number.
  public var initialOffset: CGFloat = 0
}

// MARK: - Compatibility with the original layout API

public enum Base: Sendable { case leading }
public typealias ItemAt = SlipperyFlowLayout.Position
public enum Center: Sendable { case cropping, normal }
public enum HighlightItem: Sendable {
  case center(Center)
  case custom(Base, ItemAt)
}

extension SlipperyFlowLayout {
  public var minimumScaleFactor: CGFloat {
    get { minimumScale }
    set { minimumScale = newValue }
  }

  public var minimumOpacityFactor: CGFloat {
    get { minimumOpacity }
    set { minimumOpacity = newValue }
  }

  public static func configureLayout(
    collectionView: UICollectionView,
    itemSize: CGSize,
    minimumLineSpacing: CGFloat,
    highlightOption: HighlightItem = .center(.normal)
  ) -> SlipperyFlowLayout {
    let focus: Focus
    switch highlightOption {
    case .center(.normal): focus = .centered
    case .center(.cropping): focus = .cropped
    case .custom(.leading, let slot): focus = .leading(slot)
    }
    let layout = install(
      on: collectionView, itemSize: itemSize, spacing: minimumLineSpacing, focus: focus)
    if case .leading = focus {
      layout.legacyLeading = true
      layout.previousGeometry = nil
      layout.synchronizeGeometry()
    }
    return layout
  }

  public func updateOffset(item: Int) -> CGFloat {
    if legacyLeading, case .leading(let position) = focus {
      guard item > position.rawValue else { return initialOffset }
      let offset = CGFloat(item - position.rawValue - 1) * geometry.stride
      return initialOffset + offset - itemSize.width / 2
    }
    return contentOffset(forItemAt: item).x
  }
}
