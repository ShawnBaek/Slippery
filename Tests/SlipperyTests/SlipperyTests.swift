import Slippery
import UIKit
import XCTest

@MainActor
final class SlipperyTests: XCTestCase {
  func testConfigureLayoutPreservesPublicConfiguration() {
    let collectionView = makeCollectionView()

    let layout = SlipperyFlowLayout.configureLayout(
      collectionView: collectionView,
      itemSize: CGSize(width: 100, height: 120),
      minimumLineSpacing: 20
    )

    XCTAssertTrue(collectionView.collectionViewLayout === layout)
    XCTAssertEqual(collectionView.decelerationRate, .fast)
    XCTAssertEqual(layout.scrollDirection, .horizontal)
    XCTAssertEqual(layout.itemSize, CGSize(width: 100, height: 120))
    XCTAssertEqual(layout.minimumLineSpacing, 20)
  }

  func testInstallReturnsAndConfiguresCenteredLayout() {
    let collectionView = makeCollectionView()

    let layout = SlipperyFlowLayout.install(
      on: collectionView,
      itemSize: CGSize(width: 100, height: 120),
      spacing: 20,
      focus: .centered
    )

    XCTAssertTrue(collectionView.collectionViewLayout === layout)
    XCTAssertEqual(layout.itemSize, CGSize(width: 100, height: 120))
    XCTAssertEqual(layout.minimumLineSpacing, 20)
  }

  func testInstallAcceptsCroppedAndLeadingFocus() {
    let croppedCollectionView = makeCollectionView()
    let cropped = SlipperyFlowLayout.install(
      on: croppedCollectionView,
      itemSize: CGSize(width: 100, height: 120),
      spacing: 20,
      focus: .cropped
    )
    let leadingCollectionView = makeCollectionView()
    let leading = SlipperyFlowLayout.install(
      on: leadingCollectionView,
      itemSize: CGSize(width: 100, height: 120),
      spacing: 20,
      focus: .leading(.third)
    )

    XCTAssertTrue(croppedCollectionView.collectionViewLayout === cropped)
    XCTAssertTrue(leadingCollectionView.collectionViewLayout === leading)
  }

  func testInitializerWorksWhenPassedToCollectionViewAndPreservesDecelerationRate() throws {
    let layout = SlipperyFlowLayout(
      itemSize: CGSize(width: 100, height: 120),
      minimumLineSpacing: 20,
      focus: .leading(.second)
    )
    let collectionView = UICollectionView(
      frame: CGRect(x: 0, y: 0, width: 320, height: 200),
      collectionViewLayout: layout
    )
    let dataSource = CollectionViewDataSource(itemCount: 5)
    defer { withExtendedLifetime(dataSource) {} }
    collectionView.register(
      UICollectionViewCell.self,
      forCellWithReuseIdentifier: CollectionViewDataSource.reuseIdentifier
    )
    collectionView.dataSource = dataSource
    collectionView.reloadData()
    collectionView.layoutIfNeeded()
    layout.scrollToItem(at: 1, animated: false)
    collectionView.layoutIfNeeded()

    let item = try XCTUnwrap(layout.layoutAttributesForItem(at: IndexPath(item: 1, section: 0)))
    XCTAssertEqual(layout.focus, .leading(.second))
    XCTAssertEqual(layout.focusedItemIndex, 1)
    XCTAssertEqual(item.center.x - collectionView.contentOffset.x, 170, accuracy: 0.001)
    XCTAssertEqual(collectionView.decelerationRate, .normal)
  }

  func testInitializerWorksWhenAssignedToExistingCollectionView() throws {
    let collectionView = makeCollectionView()
    collectionView.decelerationRate = .fast
    let layout = SlipperyFlowLayout(itemSize: CGSize(width: 100, height: 120))
    let dataSource = CollectionViewDataSource(itemCount: 5)
    defer { withExtendedLifetime(dataSource) {} }
    collectionView.register(
      UICollectionViewCell.self,
      forCellWithReuseIdentifier: CollectionViewDataSource.reuseIdentifier
    )
    collectionView.dataSource = dataSource

    collectionView.collectionViewLayout = layout
    collectionView.reloadData()
    collectionView.layoutIfNeeded()
    layout.scrollToItem(at: 1, animated: false)
    collectionView.layoutIfNeeded()

    let item = try XCTUnwrap(layout.layoutAttributesForItem(at: IndexPath(item: 1, section: 0)))
    XCTAssertEqual(layout.focus, .centered)
    XCTAssertEqual(layout.focusedItemIndex, 1)
    XCTAssertEqual(item.center.x - collectionView.contentOffset.x, 160, accuracy: 0.001)
    XCTAssertEqual(collectionView.decelerationRate, .fast)
  }

  func testDiffableApplyPreservesFocusedIdentifierAcrossInsertionAndReordering() async {
    let collectionView = makeCollectionView()
    let layout = SlipperyFlowLayout.install(
      on: collectionView,
      itemSize: CGSize(width: 100, height: 120),
      spacing: 20,
      focus: .centered
    )
    let registration = UICollectionView.CellRegistration<UICollectionViewCell, String> {
      cell, _, identifier in
      var content = UIListContentConfiguration.cell()
      content.text = identifier
      cell.contentConfiguration = content
    }
    let source = UICollectionViewDiffableDataSource<Int, String>(collectionView: collectionView) {
      collectionView, indexPath, identifier in
      collectionView.dequeueConfiguredReusableCell(
        using: registration, for: indexPath, item: identifier)
    }

    var snapshot = NSDiffableDataSourceSnapshot<Int, String>()
    snapshot.appendSections([0])
    snapshot.appendItems(["alpha", "bravo", "charlie"])
    await source.apply(snapshot, animatingDifferences: false, preservingFocusIn: layout)
    collectionView.layoutIfNeeded()
    layout.scrollToItem(at: 1, animated: false)

    snapshot.deleteAllItems()
    snapshot.appendSections([0])
    snapshot.appendItems(["new", "charlie", "bravo", "alpha"])
    await source.apply(snapshot, animatingDifferences: false, preservingFocusIn: layout)
    collectionView.layoutIfNeeded()

    XCTAssertEqual(layout.focusedItemIndex, 2)
  }

  func testDiffableApplyFallsBackAfterDeletionThenHandlesEmptyAndRepopulation() async {
    let collectionView = makeCollectionView()
    let layout = SlipperyFlowLayout.install(
      on: collectionView,
      itemSize: CGSize(width: 100, height: 120),
      spacing: 20,
      focus: .centered
    )
    let registration = UICollectionView.CellRegistration<UICollectionViewCell, String> {
      cell, _, identifier in
      var content = UIListContentConfiguration.cell()
      content.text = identifier
      cell.contentConfiguration = content
    }
    let source = UICollectionViewDiffableDataSource<Int, String>(collectionView: collectionView) {
      collectionView, indexPath, identifier in
      collectionView.dequeueConfiguredReusableCell(
        using: registration, for: indexPath, item: identifier)
    }

    var snapshot = NSDiffableDataSourceSnapshot<Int, String>()
    snapshot.appendSections([0])
    snapshot.appendItems(["alpha", "bravo", "charlie"])
    await source.apply(snapshot, animatingDifferences: false, preservingFocusIn: layout)
    collectionView.layoutIfNeeded()
    layout.scrollToItem(at: 2, animated: false)

    snapshot.deleteAllItems()
    snapshot.appendSections([0])
    snapshot.appendItems(["alpha", "bravo"])
    await source.apply(snapshot, animatingDifferences: false, preservingFocusIn: layout)
    collectionView.layoutIfNeeded()
    XCTAssertEqual(layout.focusedItemIndex, 1)

    snapshot.deleteAllItems()
    snapshot.appendSections([0])
    await source.apply(snapshot, animatingDifferences: false, preservingFocusIn: layout)
    collectionView.layoutIfNeeded()
    XCTAssertNil(layout.focusedItemIndex)

    snapshot.appendItems(["delta", "echo"])
    await source.apply(snapshot, animatingDifferences: false, preservingFocusIn: layout)
    collectionView.layoutIfNeeded()
    XCTAssertEqual(layout.focusedItemIndex, 0)
  }

  func testEffectsClampAndPreserveIndependentValueSnapshotsWithLegacyAliases() {
    let clamped = SlipperyFlowLayout.Effects(minimumScale: -1, minimumOpacity: 2)
    XCTAssertEqual(clamped.minimumScale, 0, accuracy: 0.001)
    XCTAssertEqual(clamped.minimumOpacity, 1, accuracy: 0.001)
    XCTAssertEqual(SlipperyFlowLayout.Effects.none.minimumScale, 1, accuracy: 0.001)
    XCTAssertEqual(SlipperyFlowLayout.Effects.none.minimumOpacity, 1, accuracy: 0.001)

    let fixture = CollectionViewFixture()
    fixture.layout.effects = SlipperyFlowLayout.Effects(minimumScale: 0.25, minimumOpacity: 0.75)
    let snapshot = fixture.layout.effects
    fixture.layout.minimumScaleFactor = 0.4
    fixture.layout.minimumOpacityFactor = 0.6

    XCTAssertEqual(snapshot, SlipperyFlowLayout.Effects(minimumScale: 0.25, minimumOpacity: 0.75))
    XCTAssertEqual(fixture.layout.effects.minimumScale, 0.4, accuracy: 0.001)
    XCTAssertEqual(fixture.layout.effects.minimumOpacity, 0.6, accuracy: 0.001)
  }

  func testNoneEffectsDisableVisualsWithoutChangingFocusOrSnapping() throws {
    let fixture = CollectionViewFixture()
    fixture.layout.effects = .none
    fixture.layout.scrollToItem(at: 2, animated: false)
    fixture.collectionView.layoutIfNeeded()

    let attributes = try XCTUnwrap(
      fixture.layout.layoutAttributesForElements(in: fixture.collectionView.bounds)
    )
    let item = try XCTUnwrap(
      attributes.first { $0.representedElementCategory == .cell && $0.indexPath.item == 1 }
    )
    let target = fixture.layout.targetContentOffset(
      forProposedContentOffset: fixture.collectionView.contentOffset,
      withScrollingVelocity: .zero
    )

    XCTAssertEqual(item.transform3D.m11, 1, accuracy: 0.001)
    XCTAssertEqual(item.alpha, 1, accuracy: 0.001)
    XCTAssertEqual(fixture.layout.focusedItemIndex, 2)
    XCTAssertEqual(target, fixture.layout.contentOffset(forItemAt: 2))
  }

  func testModernMinimumScaleAndOpacityClampAndUpdateLegacyFactors() {
    let fixture = CollectionViewFixture()
    let layout = fixture.layout

    XCTAssertEqual(layout.minimumScaleFactor, 0.5, accuracy: 0.001)
    XCTAssertEqual(layout.minimumOpacityFactor, 0.5, accuracy: 0.001)

    layout.minimumScale = -1
    layout.minimumOpacity = 2

    XCTAssertEqual(layout.minimumScale, 0, accuracy: 0.001)
    XCTAssertEqual(layout.minimumOpacity, 1, accuracy: 0.001)
    XCTAssertEqual(layout.minimumScaleFactor, 0, accuracy: 0.001)
    XCTAssertEqual(layout.minimumOpacityFactor, 1, accuracy: 0.001)
  }

  func testModernMinimumScaleAndOpacityApplyAtHalfPage() throws {
    let fixture = CollectionViewFixture()
    fixture.layout.minimumScale = 0.25
    fixture.layout.minimumOpacity = 0.75
    fixture.collectionView.contentOffset.x = -50

    let attributes = try XCTUnwrap(
      fixture.layout.layoutAttributesForElements(in: fixture.collectionView.bounds)
    )
    let secondItem = try XCTUnwrap(
      attributes.first { $0.representedElementCategory == .cell && $0.indexPath.item == 1 }
    )

    XCTAssertEqual(secondItem.transform3D.m11, 0.625, accuracy: 0.001)
    XCTAssertEqual(secondItem.alpha, 0.875, accuracy: 0.001)
  }

  func testContentOffsetIsZeroBasedAndUpdatesAfterItemSizeChanges() {
    let fixture = CollectionViewFixture()

    XCTAssertEqual(fixture.layout.contentOffset(forItemAt: 0), CGPoint(x: -110, y: 0))
    XCTAssertEqual(fixture.layout.contentOffset(forItemAt: 2), CGPoint(x: 130, y: 0))

    fixture.layout.itemSize = CGSize(width: 140, height: 120)
    fixture.layout.invalidateLayout()

    XCTAssertEqual(fixture.layout.contentOffset(forItemAt: 2), CGPoint(x: 230, y: 0))
  }

  func testFocusedItemIndexTracksScrollingAndIgnoresOutOfBoundsItems() {
    let emptyFixture = CollectionViewFixture(itemCount: 0)
    XCTAssertNil(emptyFixture.layout.focusedItemIndex)

    let fixture = CollectionViewFixture()
    fixture.layout.scrollToItem(at: 2, animated: false)
    fixture.collectionView.layoutIfNeeded()

    XCTAssertEqual(fixture.layout.focusedItemIndex, 2)

    fixture.layout.scrollToItem(at: 20, animated: false)
    fixture.collectionView.layoutIfNeeded()

    XCTAssertEqual(fixture.layout.focusedItemIndex, 2)
  }

  func testCenterModeOffsetCalculation() {
    let collectionView = makeCollectionView()
    let layout = SlipperyFlowLayout.configureLayout(
      collectionView: collectionView,
      itemSize: CGSize(width: 100, height: 120),
      minimumLineSpacing: 20,
      highlightOption: .center(.normal)
    )

    layout.invalidateLayout()

    XCTAssertEqual(layout.initialOffset, 0, accuracy: 0.001)
    XCTAssertEqual(layout.updateOffset(item: 0), -110, accuracy: 0.001)
    XCTAssertEqual(layout.updateOffset(item: 2), 130, accuracy: 0.001)
  }

  func testCroppingModePreservesInsetsAndOffsets() {
    let fixture = CollectionViewFixture(highlightOption: .center(.cropping))

    XCTAssertEqual(fixture.layout.initialOffset, 120, accuracy: 0.001)
    XCTAssertEqual(fixture.collectionView.contentInset.left, -10, accuracy: 0.001)
    XCTAssertEqual(fixture.collectionView.contentInset.right, -10, accuracy: 0.001)
    XCTAssertEqual(fixture.collectionView.contentOffset.x, 10, accuracy: 0.001)
    XCTAssertEqual(fixture.layout.updateOffset(item: 1), 10, accuracy: 0.001)
  }

  func testCustomModeRetainsLeadingItemOffset() {
    let collectionView = makeCollectionView()
    let layout = SlipperyFlowLayout.configureLayout(
      collectionView: collectionView,
      itemSize: CGSize(width: 100, height: 120),
      minimumLineSpacing: 20,
      highlightOption: .custom(.leading, .third)
    )

    layout.invalidateLayout()

    XCTAssertEqual(layout.initialOffset, 290, accuracy: 0.001)
    XCTAssertEqual(layout.updateOffset(item: 3), 290, accuracy: 0.001)
    XCTAssertEqual(layout.updateOffset(item: 4), 240, accuracy: 0.001)
    XCTAssertEqual(layout.updateOffset(item: 5), 360, accuracy: 0.001)
  }

  func testTargetContentOffsetSnapsToClosestCenteredItem() {
    let fixture = CollectionViewFixture()

    let target = fixture.layout.targetContentOffset(
      forProposedContentOffset: .zero,
      withScrollingVelocity: .zero
    )

    XCTAssertEqual(target.x, 10, accuracy: 0.001)
    XCTAssertEqual(target.y, 0, accuracy: 0.001)
  }

  func testTargetContentOffsetAdvancesOnePageWithForwardVelocity() {
    let fixture = CollectionViewFixture()
    fixture.collectionView.contentOffset = CGPoint(x: 100, y: 0)

    let target = fixture.layout.targetContentOffset(
      forProposedContentOffset: .zero,
      withScrollingVelocity: CGPoint(x: 1, y: 0)
    )

    XCTAssertEqual(target.x, 130, accuracy: 0.001)
  }

  func testLayoutAttributesApplyScaleAndOpacity() throws {
    let fixture = CollectionViewFixture()
    let attributes = try XCTUnwrap(
      fixture.layout.layoutAttributesForElements(in: fixture.collectionView.bounds)
    )
    let firstItem = try XCTUnwrap(
      attributes.first { $0.representedElementCategory == .cell && $0.indexPath.item == 0 }
    )
    let secondItem = try XCTUnwrap(
      attributes.first { $0.representedElementCategory == .cell && $0.indexPath.item == 1 }
    )

    XCTAssertEqual(firstItem.transform3D.m11, 1, accuracy: 0.001)
    XCTAssertEqual(firstItem.alpha, 1, accuracy: 0.001)
    XCTAssertEqual(secondItem.transform3D.m11, 0.5, accuracy: 0.001)
    XCTAssertEqual(secondItem.alpha, 0.5, accuracy: 0.001)
  }

  func testLeadingSecondKeepsMiddleItemFocusedAfterCenteredReinstall() throws {
    let fixture = CollectionViewFixture()
    let view = fixture.collectionView
    view.bounds.size.height = 120
    let leading = SlipperyFlowLayout.install(
      on: view, itemSize: CGSize(width: 56, height: 120), spacing: 10, focus: .leading(.second)
    )
    leading.scrollToItem(at: 2, animated: false)
    view.layoutIfNeeded()

    let index = try XCTUnwrap(leading.focusedItemIndex)
    XCTAssertEqual(index, 2)
    let leadingItem = try XCTUnwrap(
      leading.layoutAttributesForItem(at: IndexPath(item: index, section: 0)))
    XCTAssertEqual(leadingItem.center.x - view.contentOffset.x, 94, accuracy: 0.001)
    XCTAssertEqual(leadingItem.transform3D.m11, 1, accuracy: 0.001)
    XCTAssertEqual(leadingItem.alpha, 1, accuracy: 0.001)
    view.contentOffset = leading.targetContentOffset(
      forProposedContentOffset: view.contentOffset, withScrollingVelocity: .zero
    )
    XCTAssertEqual(leading.focusedItemIndex, index)

    let centered = SlipperyFlowLayout.install(
      on: view, itemSize: CGSize(width: 56, height: 120), spacing: 10, focus: .centered
    )
    centered.scrollToItem(at: index, animated: false)
    view.layoutIfNeeded()
    let centeredItem = try XCTUnwrap(
      centered.layoutAttributesForItem(at: IndexPath(item: index, section: 0)))
    XCTAssertEqual(centeredItem.center.x - view.contentOffset.x, 160, accuracy: 0.001)
  }

  func testLeadingSlotAndCenteredResizeKeepTheSelectedItem() {
    let fixture = CollectionViewFixture()
    let view = fixture.collectionView
    fixture.layout.scrollToItem(at: 3, animated: false)
    view.bounds.size.width = 420
    view.layoutIfNeeded()
    XCTAssertEqual(fixture.layout.focusedItemIndex, 3)
    XCTAssertEqual(view.contentOffset.x, 200, accuracy: 0.001)

    let layout = SlipperyFlowLayout.install(
      on: view, itemSize: CGSize(width: 100, height: 120), spacing: 20, focus: .leading(.third)
    )
    XCTAssertEqual(layout.contentOffset(forItemAt: 2).x, 0)
    for index in [0, 2, 4] {
      layout.scrollToItem(at: index, animated: false)
      XCTAssertEqual(layout.focusedItemIndex, index)
    }
  }

  func testCroppedEdgesAndShortLists() {
    let fixture = CollectionViewFixture(highlightOption: .center(.cropping))
    fixture.layout.scrollToItem(at: 0, animated: false)
    XCTAssertEqual(fixture.layout.focusedItemIndex, 1)
    fixture.layout.scrollToItem(at: 4, animated: false)
    XCTAssertEqual(fixture.layout.focusedItemIndex, 3)

    let pair = CollectionViewFixture(itemCount: 2, highlightOption: .center(.cropping))
    XCTAssertEqual(pair.collectionView.contentInset.left, 110)
    XCTAssertEqual(pair.layout.focusedItemIndex, 0)
    pair.layout.scrollToItem(at: 1, animated: false)
    XCTAssertEqual(pair.layout.focusedItemIndex, 1)
  }

  func testBackwardSnapAndBounds() {
    let fixture = CollectionViewFixture()
    fixture.collectionView.contentOffset.x = 80
    let target = fixture.layout.targetContentOffset(
      forProposedContentOffset: CGPoint(x: 120, y: 7), withScrollingVelocity: CGPoint(x: -1, y: 0)
    )
    XCTAssertEqual(target, CGPoint(x: 10, y: 7))
    let edge = fixture.layout.targetContentOffset(
      forProposedContentOffset: CGPoint(x: -900, y: 0), withScrollingVelocity: .zero
    )
    XCTAssertEqual(edge.x, -110)
  }

  private func makeCollectionView() -> UICollectionView {
    UICollectionView(
      frame: CGRect(x: 0, y: 0, width: 320, height: 200),
      collectionViewLayout: UICollectionViewFlowLayout()
    )
  }
}

@MainActor
private final class CollectionViewFixture {
  let collectionView: UICollectionView
  let dataSource: CollectionViewDataSource
  let layout: SlipperyFlowLayout

  init(itemCount: Int = 5, highlightOption: HighlightItem = .center(.normal)) {
    let collectionView = UICollectionView(
      frame: CGRect(x: 0, y: 0, width: 320, height: 200),
      collectionViewLayout: UICollectionViewFlowLayout()
    )
    let dataSource = CollectionViewDataSource(itemCount: itemCount)

    collectionView.register(
      UICollectionViewCell.self,
      forCellWithReuseIdentifier: CollectionViewDataSource.reuseIdentifier
    )
    collectionView.dataSource = dataSource

    let layout = SlipperyFlowLayout.configureLayout(
      collectionView: collectionView,
      itemSize: CGSize(width: 100, height: 120),
      minimumLineSpacing: 20,
      highlightOption: highlightOption
    )

    collectionView.reloadData()
    layout.invalidateLayout()
    collectionView.layoutIfNeeded()

    self.collectionView = collectionView
    self.dataSource = dataSource
    self.layout = layout
  }
}

@MainActor
private final class CollectionViewDataSource: NSObject, UICollectionViewDataSource {
  static let reuseIdentifier = "Cell"

  private let itemCount: Int

  init(itemCount: Int) {
    self.itemCount = itemCount
  }

  func collectionView(
    _ collectionView: UICollectionView,
    numberOfItemsInSection section: Int
  ) -> Int {
    itemCount
  }

  func collectionView(
    _ collectionView: UICollectionView,
    cellForItemAt indexPath: IndexPath
  ) -> UICollectionViewCell {
    collectionView.dequeueReusableCell(
      withReuseIdentifier: Self.reuseIdentifier,
      for: indexPath
    )
  }
}
