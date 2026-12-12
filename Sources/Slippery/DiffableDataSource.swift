import UIKit

extension UICollectionViewDiffableDataSource {
  /// Apply a single-section snapshot and keep the focused identifier at its stop.
  ///
  /// If the item disappears, keep its previous position or the last available stop.
  /// Await each update before submitting another. UIKit still owns the diff animation.
  @MainActor
  public func apply(
    _ snapshot: NSDiffableDataSourceSnapshot<SectionIdentifierType, ItemIdentifierType>,
    animatingDifferences: Bool = true,
    preservingFocusIn layout: SlipperyFlowLayout
  ) async {
    let previousIndex = layout.focusedItemIndex
    let identifier = previousIndex.flatMap { itemIdentifier(for: IndexPath(item: $0, section: 0)) }

    await apply(snapshot, animatingDifferences: animatingDifferences)

    guard !Task.isCancelled,
      let view = layout.collectionView, view.collectionViewLayout === layout,
      view.dataSource === self,
      !view.isDragging, !view.isDecelerating, view.numberOfSections == 1
    else { return }
    let count = view.numberOfItems(inSection: 0)
    guard count > 0 else { return }
    let updatedIndex = identifier.flatMap { indexPath(for: $0)?.item }
    let target = updatedIndex ?? min(previousIndex ?? 0, count - 1)
    layout.scrollToItem(at: target, animated: false)
  }
}
