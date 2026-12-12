import Slippery
import UIKit

final class PickerViewController: UIViewController {
  enum Mode {
    case dates
    case numbers

    var title: String {
      switch self {
      case .dates: return "Dates"
      case .numbers: return "Numbers"
      }
    }

    var focus: SlipperyFlowLayout.Focus {
      switch self {
      case .dates: return .centered
      case .numbers: return .leading(.third)
      }
    }

    var itemSize: CGSize {
      switch self {
      case .dates: return CGSize(width: 108, height: 116)
      case .numbers: return CGSize(width: 84, height: 108)
      }
    }

    var items: [PickerItem] {
      switch self {
      case .dates:
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        return (-7...7).compactMap { offset in
          guard let date = calendar.date(byAdding: .day, value: offset, to: today) else {
            return nil
          }
          return PickerItem(
            title: date.formatted(.dateTime.weekday(.abbreviated)),
            detail: date.formatted(.dateTime.month(.abbreviated).day())
          )
        }
      case .numbers:
        return (1...24).map { number in
          PickerItem(title: "\(number)", detail: number == 1 ? "item" : "items")
        }
      }
    }
  }

  private let mode: Mode
  private let items: [PickerItem]
  private let titleLabel = UILabel()
  private let focusedValueLabel = UILabel()
  private let collectionView = UICollectionView(
    frame: .zero, collectionViewLayout: UICollectionViewFlowLayout())
  private var layout: SlipperyFlowLayout?
  private var focusedIndex: Int?
  private var dataSource: UICollectionViewDiffableDataSource<Int, PickerItem>?
  private var positioned = false

  init(mode: Mode) {
    self.mode = mode
    items = mode.items
    super.init(nibName: nil, bundle: nil)
    title = mode.title
    tabBarItem = UITabBarItem(
      title: mode.title,
      image: UIImage(systemName: mode == .dates ? "calendar" : "number"),
      selectedImage: nil
    )
  }

  required init?(coder: NSCoder) {
    nil
  }

  override func viewDidLoad() {
    super.viewDidLoad()
    view.backgroundColor = .systemBackground
    configureLabels()
    configureCollectionView()
  }

  override func viewDidLayoutSubviews() {
    super.viewDidLayoutSubviews()
    if !positioned && collectionView.bounds.width > 0 {
      positioned = true
      layout?.scrollToItem(at: mode == .dates ? items.count / 2 : 2, animated: false)
    }
    updateFocusedValue()
  }

  private func configureLabels() {
    titleLabel.text = mode.title
    titleLabel.font = .preferredFont(forTextStyle: .largeTitle)
    titleLabel.adjustsFontForContentSizeCategory = true
    titleLabel.textColor = .label

    focusedValueLabel.font = .preferredFont(forTextStyle: .headline)
    focusedValueLabel.adjustsFontForContentSizeCategory = true
    focusedValueLabel.textColor = .secondaryLabel
    focusedValueLabel.accessibilityTraits = .updatesFrequently

    let stack = UIStackView(arrangedSubviews: [titleLabel, focusedValueLabel])
    stack.axis = .vertical
    stack.spacing = 6
    stack.translatesAutoresizingMaskIntoConstraints = false
    view.addSubview(stack)
    NSLayoutConstraint.activate([
      stack.leadingAnchor.constraint(equalTo: view.layoutMarginsGuide.leadingAnchor),
      stack.trailingAnchor.constraint(equalTo: view.layoutMarginsGuide.trailingAnchor),
      stack.topAnchor.constraint(
        equalTo: view.safeAreaLayoutGuide.topAnchor,
        constant: ExampleStyle.topSpacing(for: traitCollection) + 10),
    ])
  }

  private func configureCollectionView() {
    collectionView.translatesAutoresizingMaskIntoConstraints = false
    collectionView.backgroundColor = .clear
    collectionView.showsHorizontalScrollIndicator = false
    collectionView.delegate = self
    let registration = UICollectionView.CellRegistration<PickerCell, PickerItem> {
      [weak self] cell, path, item in
      cell.configure(with: item, isFocused: path.item == self?.layout?.focusedItemIndex)
    }
    let source = UICollectionViewDiffableDataSource<Int, PickerItem>(collectionView: collectionView)
    { view, path, item in
      view.dequeueConfiguredReusableCell(using: registration, for: path, item: item)
    }
    dataSource = source
    var snapshot = NSDiffableDataSourceSnapshot<Int, PickerItem>()
    snapshot.appendSections([0])
    snapshot.appendItems(items)
    source.apply(snapshot, animatingDifferences: false)
    collectionView.contentInsetAdjustmentBehavior = .never
    view.addSubview(collectionView)
    NSLayoutConstraint.activate([
      collectionView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
      collectionView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
      collectionView.topAnchor.constraint(equalTo: focusedValueLabel.bottomAnchor, constant: 28),
      collectionView.heightAnchor.constraint(equalToConstant: mode.itemSize.height + 32),
    ])

    layout = SlipperyFlowLayout.install(
      on: collectionView,
      itemSize: mode.itemSize,
      spacing: 16,
      focus: mode.focus
    )
  }

  private func updateFocusedValue() {
    guard let index = layout?.focusedItemIndex, items.indices.contains(index) else {
      focusedValueLabel.text = nil
      return
    }
    guard focusedIndex != index else { return }
    focusedIndex = index
    let item = items[index]
    focusedValueLabel.text = "Focused: \(item.title) · \(item.detail)"
    for cell in collectionView.visibleCells {
      guard let pickerCell = cell as? PickerCell,
        let indexPath = collectionView.indexPath(for: pickerCell)
      else { continue }
      pickerCell.configure(with: items[indexPath.item], isFocused: indexPath.item == index)
    }
  }
}

extension PickerViewController: UICollectionViewDelegate {
  func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
    layout?.scrollToItem(at: indexPath.item, animated: !UIAccessibility.isReduceMotionEnabled)
    updateFocusedValue()
  }

  func scrollViewDidScroll(_ scrollView: UIScrollView) {
    updateFocusedValue()
  }
}
