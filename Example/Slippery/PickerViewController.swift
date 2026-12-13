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
          PickerItem(title: "\(number)", detail: "")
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
  private let position = UISegmentedControl(items: ["First", "Second", "Third", "Center"])
  private let stops: [SlipperyFlowLayout.Focus] = [
    .leading(.first), .leading(.second), .leading(.third), .centered,
  ]
  private let marker = UIView()
  private let edges = CAGradientLayer()
  private lazy var markerCenter = marker.centerXAnchor.constraint(
    equalTo: collectionView.leftAnchor)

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
    if mode == .numbers { configureMarker() }
  }

  override func viewDidLayoutSubviews() {
    super.viewDidLayoutSubviews()
    installLayoutIfNeeded()
  }

  private func installLayoutIfNeeded() {
    let width = collectionView.bounds.width
    guard width > 0 else { return }
    let numbers = mode == .numbers
    if numbers && !stops.indices.contains(position.selectedSegmentIndex) { return }
    let focus: SlipperyFlowLayout.Focus = numbers ? stops[position.selectedSegmentIndex] : .centered
    let spacing: CGFloat = numbers ? 6 : 16
    let count: CGFloat = width >= 344 ? 7 : 6
    let tile = min(84, floor((width - (count - 1) * spacing) / count))
    guard tile > 0 else { return }
    let size = numbers ? CGSize(width: tile, height: 76) : CGSize(width: 108, height: 116)
    if layout?.focus != focus || layout?.itemSize != size {
      // Save the data index before switching the slot that displays it.
      let index = layout?.focusedItemIndex ?? (numbers ? 7 : items.count / 2)
      let next = SlipperyFlowLayout(
        itemSize: size, minimumLineSpacing: spacing, focus: focus,
        effects: numbers ? .init(minimumScale: 0.8, minimumOpacity: 0.68) : .init()
      )
      collectionView.decelerationRate = .fast
      collectionView.collectionViewLayout = next
      layout = next
      next.scrollToItem(at: index, animated: false)
      // A layout replacement can recreate visible cells without changing the index.
      collectionView.layoutIfNeeded()
      focusedIndex = nil
    }
    if numbers, let layout {
      // Item zero's ideal offset gives us the focus point in viewport coordinates.
      markerCenter.constant = size.width / 2 - layout.contentOffset(forItemAt: 0).x
      updateEdges()
    }
    updateFocusedValue()
  }

  private func configureMarker() {
    edges.startPoint = CGPoint(x: 0, y: 0.5)
    edges.endPoint = CGPoint(x: 1, y: 0.5)
    let clear = UIColor.clear.cgColor
    let solid = UIColor.black.cgColor
    edges.colors = [clear, solid, solid, clear]
    edges.locations = [0, 0.035, 0.965, 1]
    collectionView.layer.mask = edges
    marker.backgroundColor = .label
    marker.layer.cornerRadius = 2
    marker.translatesAutoresizingMaskIntoConstraints = false
    view.addSubview(marker)
    NSLayoutConstraint.activate([
      markerCenter, marker.widthAnchor.constraint(equalToConstant: 20),
      marker.heightAnchor.constraint(equalToConstant: 4),
      marker.topAnchor.constraint(equalTo: collectionView.bottomAnchor),
    ])
  }

  private func updateEdges() {
    // Keep the fade at the edges of the viewport as the content moves.
    CATransaction.begin()
    CATransaction.setDisableActions(true)
    edges.frame = collectionView.bounds
    CATransaction.commit()
  }

  private func configureLabels() {
    titleLabel.text = mode == .numbers ? "Highlight position" : mode.title
    titleLabel.numberOfLines = 0
    titleLabel.font = .preferredFont(forTextStyle: .largeTitle)
    titleLabel.adjustsFontForContentSizeCategory = true
    titleLabel.textColor = .label

    focusedValueLabel.font = .preferredFont(forTextStyle: .headline)
    focusedValueLabel.adjustsFontForContentSizeCategory = true
    focusedValueLabel.textColor = .secondaryLabel
    focusedValueLabel.accessibilityTraits = .updatesFrequently

    let stack = UIStackView(arrangedSubviews: [titleLabel, focusedValueLabel])
    if mode == .numbers {
      position.selectedSegmentIndex = 1
      position.accessibilityLabel = "Highlight position"
      position.addAction(
        UIAction { [weak self] _ in self?.installLayoutIfNeeded() }, for: .valueChanged)
      stack.insertArrangedSubview(position, at: 1)
      stack.setCustomSpacing(18, after: titleLabel)
      stack.setCustomSpacing(16, after: position)
      focusedValueLabel.font = .monospacedSystemFont(ofSize: 15, weight: .medium)
      focusedValueLabel.adjustsFontSizeToFitWidth = true
    }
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
      collectionView.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor),
      collectionView.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor),
      collectionView.topAnchor.constraint(equalTo: focusedValueLabel.bottomAnchor, constant: 12),
      collectionView.heightAnchor.constraint(equalToConstant: mode == .numbers ? 100 : 148),
    ])
  }

  private func updateFocusedValue() {
    guard let index = layout?.focusedItemIndex, items.indices.contains(index) else {
      focusedValueLabel.text = nil
      return
    }
    guard focusedIndex != index else { return }
    focusedIndex = index
    let item = items[index]
    focusedValueLabel.text =
      mode == .numbers
      ? "focusedItemIndex = \(index)   ·   Item \(item.title)"
      : "Focused: \(item.title) · \(item.detail)"
    for cell in collectionView.visibleCells {
      guard let pickerCell = cell as? PickerCell,
        let indexPath = collectionView.indexPath(for: pickerCell)
      else { continue }
      pickerCell.configure(with: items[indexPath.item], isFocused: indexPath.item == index)
    }
  }
}

extension PickerViewController: UICollectionViewDelegate {
  func collectionView(
    _ collectionView: UICollectionView, willDisplay cell: UICollectionViewCell,
    forItemAt indexPath: IndexPath
  ) {
    guard let cell = cell as? PickerCell else { return }
    cell.configure(
      with: items[indexPath.item], isFocused: indexPath.item == layout?.focusedItemIndex)
  }

  func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
    layout?.scrollToItem(at: indexPath.item, animated: !UIAccessibility.isReduceMotionEnabled)
    updateFocusedValue()
  }

  func scrollViewDidScroll(_ scrollView: UIScrollView) {
    if mode == .numbers { updateEdges() }
    updateFocusedValue()
  }
}
