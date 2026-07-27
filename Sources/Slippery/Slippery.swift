//
//  SlipperyFlowLayout.swift
//  Slippery
//
//  Created by BaekSungwook on 1/28/18.
//

import UIKit

public enum Base: Sendable {
    case leading
}

public enum ItemAt: Int, Sendable {
    case first = 1
    case second
    case third
    case fourth
    case fifth
}

public enum Center: Sendable {
    case cropping
    case normal
}

public enum HighlightItem: Sendable {
    case center(Center)
    case custom(Base, ItemAt)
}

@MainActor
public class SlipperyFlowLayout: UICollectionViewFlowLayout {
    private var lastCollectionViewSize: CGSize = .zero

    private var baseOffset: CGFloat = 200
    public var minimumScaleFactor: CGFloat = 0.5
    public var minimumOpacityFactor: CGFloat = 0.5

    private var pageWidth: CGFloat = 0 {
        didSet {
            baseOffset = pageWidth
        }
    }

    private var itemCenter: CGFloat = 0
    private var boundsCenter: CGFloat = 0
    private var customOffset: CGFloat = 0

    private var highlightOffsetForCell: HighlightItem = .center(.normal)
    public var initialOffset: CGFloat = 0

    public static func configureLayout(
        collectionView: UICollectionView,
        itemSize: CGSize,
        minimumLineSpacing: CGFloat,
        highlightOption: HighlightItem = .center(.normal)
    ) -> SlipperyFlowLayout {
        let layout = SlipperyFlowLayout()
        assert(
            itemSize.height.isLessThanOrEqualTo(collectionView.bounds.height),
            "Item height should be less than or equal to the collection view height"
        )
        layout.scrollDirection = .horizontal
        layout.minimumLineSpacing = minimumLineSpacing
        layout.itemSize = itemSize
        layout.highlightOffsetForCell = highlightOption
        collectionView.decelerationRate = .fast
        collectionView.collectionViewLayout = layout
        return layout
    }

    public func updateOffset(item: Int) -> CGFloat {
        guard let collectionView else {
            return initialOffset
        }

        let inset = collectionView.bounds.width / 2 - itemSize.width / 2
        let cropInset = -(itemSize.width - (inset - minimumLineSpacing))

        switch highlightOffsetForCell {
        case .center(.cropping):
            return -cropInset + initialOffset + CGFloat(item - 2) * pageWidth
        case .center(.normal):
            return -inset + initialOffset + CGFloat(item) * pageWidth
        case let .custom(.leading, itemAt):
            guard item - itemAt.rawValue > 0 else {
                return initialOffset
            }
            return initialOffset
                + pageWidth * CGFloat(item - itemAt.rawValue - 1)
                - itemCenter
        }
    }

    private func configureInset(for option: HighlightItem) {
        guard let collectionView else {
            return
        }

        let inset = collectionView.bounds.width / 2 - itemSize.width / 2
        let cropInset = -(itemSize.width - (inset - minimumLineSpacing))

        pageWidth = itemSize.width + minimumLineSpacing
        itemCenter = itemSize.width / 2
        boundsCenter = collectionView.bounds.width / 2

        switch option {
        case .center(.cropping):
            collectionView.contentInset = UIEdgeInsets(
                top: 0,
                left: cropInset,
                bottom: 0,
                right: cropInset
            )
            collectionView.contentOffset = CGPoint(x: -cropInset, y: 0)
            initialOffset = pageWidth
        case .center(.normal):
            collectionView.contentInset = UIEdgeInsets(
                top: 0,
                left: inset,
                bottom: 0,
                right: inset
            )
            collectionView.contentOffset = CGPoint(x: -inset, y: 0)
            initialOffset = 0
        case let .custom(.leading, itemAt):
            collectionView.contentInset = .zero
            customOffset = pageWidth * CGFloat(itemAt.rawValue - 1) + itemCenter
            initialOffset = CGFloat(itemAt.rawValue - 1) * pageWidth + itemCenter
            collectionView.contentOffset = CGPoint(x: customOffset, y: 0)
        }
    }

    public override func invalidateLayout(with context: UICollectionViewLayoutInvalidationContext) {
        super.invalidateLayout(with: context)

        guard let collectionView else {
            return
        }

        let currentCollectionViewSize = collectionView.bounds.size
        if currentCollectionViewSize != lastCollectionViewSize {
            configureInset(for: highlightOffsetForCell)
            lastCollectionViewSize = currentCollectionViewSize
        }
    }

    public override func targetContentOffset(
        forProposedContentOffset proposedContentOffset: CGPoint,
        withScrollingVelocity velocity: CGPoint
    ) -> CGPoint {
        guard let collectionView else {
            return proposedContentOffset
        }

        let collectionViewSize = collectionView.bounds.size
        let proposedRect = CGRect(
            x: proposedContentOffset.x,
            y: 0,
            width: collectionViewSize.width,
            height: collectionViewSize.height
        )

        guard let layoutAttributes = layoutAttributesForElements(in: proposedRect) else {
            return proposedContentOffset
        }

        var candidateAttributes: UICollectionViewLayoutAttributes?
        let proposedContentOffsetCenterX: CGFloat

        switch highlightOffsetForCell {
        case .custom:
            proposedContentOffsetCenterX = proposedContentOffset.x + pageWidth
        case .center:
            proposedContentOffsetCenterX = proposedContentOffset.x + boundsCenter
        }

        for attributes in layoutAttributes where attributes.representedElementCategory == .cell {
            guard let currentCandidate = candidateAttributes else {
                candidateAttributes = attributes
                continue
            }

            switch highlightOffsetForCell {
            case .custom:
                let attributesOffset = attributes.frame.minX + pageWidth
                let candidateOffset = currentCandidate.frame.minX + pageWidth
                let proposedOffset = proposedContentOffsetCenterX + pageWidth
                if abs(attributesOffset - proposedOffset) < abs(candidateOffset - proposedOffset) {
                    candidateAttributes = attributes
                }
            case .center:
                if abs(attributes.center.x - proposedContentOffsetCenterX)
                    < abs(currentCandidate.center.x - proposedContentOffsetCenterX) {
                    candidateAttributes = attributes
                }
            }
        }

        guard let candidateAttributes else {
            return proposedContentOffset
        }

        var newOffsetX: CGFloat
        switch highlightOffsetForCell {
        case .custom:
            newOffsetX = candidateAttributes.frame.minX - pageWidth
        case .center:
            newOffsetX = candidateAttributes.center.x - boundsCenter
        }

        let offset = newOffsetX - collectionView.contentOffset.x
        if (velocity.x < 0 && offset > 0) || (velocity.x > 0 && offset < 0) {
            let pageWidth = itemSize.width + minimumLineSpacing
            newOffsetX += velocity.x > 0 ? pageWidth : -pageWidth
        }

        return CGPoint(x: newOffsetX, y: proposedContentOffset.y)
    }

    public override func shouldInvalidateLayout(forBoundsChange newBounds: CGRect) -> Bool {
        return true
    }

    public override func layoutAttributesForElements(in rect: CGRect) -> [UICollectionViewLayoutAttributes]? {
        guard let collectionView else {
            return super.layoutAttributesForElements(in: rect)
        }
        guard let superAttributes = super.layoutAttributesForElements(in: rect) else {
            return nil
        }

        let contentOffset = collectionView.contentOffset
        let size = collectionView.bounds.size
        let visibleRect = CGRect(origin: contentOffset, size: size)
        let visibleCenterX: CGFloat

        switch highlightOffsetForCell {
        case .custom:
            visibleCenterX = visibleRect.minX
        case .center:
            visibleCenterX = visibleRect.midX
        }

        guard baseOffset > 0 else {
            return superAttributes.compactMap {
                $0.copy() as? UICollectionViewLayoutAttributes
            }
        }

        return superAttributes.compactMap { attribute in
            guard let newAttributes = attribute.copy() as? UICollectionViewLayoutAttributes else {
                return nil
            }

            let distanceFromCenter: CGFloat
            switch highlightOffsetForCell {
            case .custom:
                distanceFromCenter = visibleCenterX - newAttributes.center.x + customOffset
            case .center:
                distanceFromCenter = visibleCenterX - newAttributes.center.x
            }

            let absDistanceFromCenter = min(abs(distanceFromCenter), baseOffset)
            let scale = absDistanceFromCenter * (minimumScaleFactor - 1) / baseOffset + 1
            let opacity = absDistanceFromCenter * (minimumOpacityFactor - 1) / baseOffset + 1
            newAttributes.transform3D = CATransform3DMakeScale(scale, scale, 1)
            newAttributes.alpha = opacity

            return newAttributes
        }
    }
}
