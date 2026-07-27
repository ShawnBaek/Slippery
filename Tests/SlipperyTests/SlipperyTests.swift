import UIKit
import XCTest
import Slippery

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

    init(highlightOption: HighlightItem = .center(.normal)) {
        let collectionView = UICollectionView(
            frame: CGRect(x: 0, y: 0, width: 320, height: 200),
            collectionViewLayout: UICollectionViewFlowLayout()
        )
        let dataSource = CollectionViewDataSource(itemCount: 5)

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
