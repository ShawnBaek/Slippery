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

    private func makeCollectionView() -> UICollectionView {
        UICollectionView(
            frame: CGRect(x: 0, y: 0, width: 320, height: 200),
            collectionViewLayout: UICollectionViewFlowLayout()
        )
    }
}
