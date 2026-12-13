import Slippery
import UIKit

final class StaysViewController: UIViewController, UICollectionViewDelegate {
  private let stays = Stay.samples
  private let staysByID = Dictionary(uniqueKeysWithValues: Stay.samples.map { ($0.id, $0) })
  private let sortButton = UIButton(type: .system)
  private var sortedByPrice = false
  private let cards = UICollectionView(
    frame: .zero, collectionViewLayout: UICollectionViewFlowLayout())
  private let mode = UISegmentedControl(items: ["Standard", "Slippery"])
  private let page = UIPageControl()
  private let previousButton = UIButton(type: .system)
  private let nextButton = UIButton(type: .system)
  private let play = UIButton(type: .system)
  private let caption = UILabel()
  private let scale = LayoutControl(
    title: "Minimum scale", value: Float(ExampleStyle.stayEffects.minimumScale))
  private let opacity = LayoutControl(
    title: "Minimum opacity", value: Float(ExampleStyle.stayEffects.minimumOpacity))
  private var dataSource: UICollectionViewDiffableDataSource<Int, Stay.ID>?
  private var saved: Set<Stay.ID> = []
  private var layout: SlipperyFlowLayout? { cards.collectionViewLayout as? SlipperyFlowLayout }
  private var demo: Task<Void, Never>?
  #if SLIPPERY_PROFILING
    private let probe = ScrollProbe()
  #endif
  private var current = 2
  private var showingCards = false
  private var configuredSize = CGSize.zero
  private lazy var height = cards.heightAnchor.constraint(equalToConstant: 320)

  override func viewDidLoad() {
    super.viewDidLoad()
    view.backgroundColor = .systemBackground
    configureCards()
    configureControls()
    arrangeContent()
  }

  override func viewDidLayoutSubviews() {
    super.viewDidLayoutSubviews()
    let width = view.safeAreaLayoutGuide.layoutFrame.width
    guard width > 0 else { return }
    let size = ExampleStyle.cardSize(width: width, traits: traitCollection)
    guard cards.bounds.width != configuredSize.width || size.height != configuredSize.height else {
      return
    }
    height.constant = size.height
    guard cards.bounds.height == size.height, cards.bounds.width > 0 else { return }
    configuredSize = cards.bounds.size
    installLayout(size: size)
  }

  override func viewDidDisappear(_ animated: Bool) {
    super.viewDidDisappear(animated)
    stopDemo()
    #if SLIPPERY_PROFILING
      probe.end(at: nil)
    #endif
  }

  private func configureCards() {
    cards.contentInsetAdjustmentBehavior = .never
    cards.showsHorizontalScrollIndicator = false
    cards.delegate = self
    let registration = UICollectionView.CellRegistration<StayCell, Stay> {
      [weak self] cell, _, stay in
      guard let self else { return }
      cell.configure(with: stay, saved: self.saved.contains(stay.id)) { [weak self] in
        guard let self, let source = self.dataSource else { return }
        if !self.saved.insert(stay.id).inserted { self.saved.remove(stay.id) }
        var snapshot = source.snapshot()
        snapshot.reconfigureItems([stay.id])
        source.apply(snapshot, animatingDifferences: false)
      }
    }
    let source = UICollectionViewDiffableDataSource<Int, Stay.ID>(collectionView: cards) {
      [weak self] view, path, id in
      guard let stay = self?.staysByID[id] else { return nil }
      return view.dequeueConfiguredReusableCell(using: registration, for: path, item: stay)
    }
    dataSource = source
    source.apply(makeSnapshot(), animatingDifferences: false)
  }

  private func makeSnapshot() -> NSDiffableDataSourceSnapshot<Int, Stay.ID> {
    let ordered = sortedByPrice ? stays.sorted { $0.nightlyRate < $1.nightlyRate } : stays
    var snapshot = NSDiffableDataSourceSnapshot<Int, Stay.ID>()
    snapshot.appendSections([0])
    snapshot.appendItems(ordered.map(\.id))
    return snapshot
  }

  private func togglePriceOrder() async {
    guard let source = dataSource, let layout, sortButton.isEnabled else { return }
    stopDemo()
    sortButton.isEnabled = false
    mode.isEnabled = false
    defer {
      mode.isEnabled = true
      sortButton.isEnabled = self.layout != nil
    }
    sortedByPrice.toggle()
    await source.apply(
      makeSnapshot(), animatingDifferences: !UIAccessibility.isReduceMotionEnabled,
      preservingFocusIn: layout)
    sortButton.setTitle(sortedByPrice ? "Restore original order" : "Sort by price", for: .normal)
    if let index = self.layout?.focusedItemIndex { showFocus(index) }
  }

  private func configureControls() {
    sortButton.setTitle("Sort by price", for: .normal)
    sortButton.heightAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
    sortButton.addAction(
      UIAction { [weak self] _ in
        Task { await self?.togglePriceOrder() }
      }, for: .touchUpInside)
    mode.selectedSegmentIndex = 1
    mode.addAction(
      UIAction { [weak self] _ in
        guard let self, let flow = self.cards.collectionViewLayout as? UICollectionViewFlowLayout
        else { return }
        self.stopDemo()
        self.installLayout(size: flow.itemSize)
      }, for: .valueChanged)
    page.numberOfPages = stays.count
    page.pageIndicatorTintColor = .tertiaryLabel
    page.currentPageIndicatorTintColor = .label
    page.addAction(
      UIAction { [weak self] _ in
        guard let self else { return }
        self.go(to: self.page.currentPage)
      }, for: .valueChanged)
    for (button, step) in [(previousButton, -1), (nextButton, 1)] {
      button.setImage(
        UIImage(systemName: step < 0 ? "chevron.backward.circle" : "chevron.forward.circle"),
        for: .normal)
      button.setPreferredSymbolConfiguration(
        .init(pointSize: 26, weight: .light), forImageIn: .normal)
      button.accessibilityLabel = step < 0 ? "Previous stay" : "Next stay"
      button.widthAnchor.constraint(equalToConstant: 44).isActive = true
      button.heightAnchor.constraint(equalToConstant: 44).isActive = true
      button.addAction(
        UIAction { [weak self] _ in
          guard let self else { return }
          self.go(to: self.current + step)
        }, for: .touchUpInside)
    }
    play.setTitle("Play demo", for: .normal)
    play.titleLabel?.font = .preferredFont(forTextStyle: .headline)
    play.heightAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
    play.addAction(UIAction { [weak self] _ in self?.toggleDemo() }, for: .touchUpInside)
    caption.font = .preferredFont(forTextStyle: .subheadline)
    caption.adjustsFontForContentSizeCategory = true
    caption.numberOfLines = 0
    caption.textColor = .secondaryLabel
    for control in [scale, opacity] {
      control.slider.addAction(
        UIAction { [weak self] _ in self?.applyEffects() }, for: .valueChanged)
    }
    showFocus(current)
  }

  private func arrangeContent() {
    let scroll = UIScrollView()
    scroll.translatesAutoresizingMaskIntoConstraints = false
    scroll.contentInsetAdjustmentBehavior = .never
    view.addSubview(scroll)
    let title = UILabel()
    title.text = "Slippery"
    title.font = .boldSystemFont(ofSize: 26)
    title.accessibilityTraits = .header
    let heading = UILabel()
    heading.text = "Weekend stays"
    heading.font = UIFontMetrics(forTextStyle: .title2).scaledFont(for: .boldSystemFont(ofSize: 22))
    heading.numberOfLines = 0
    heading.adjustsFontForContentSizeCategory = true
    heading.accessibilityTraits = .header
    let divider = UIView()
    divider.backgroundColor = .separator
    divider.heightAnchor.constraint(equalToConstant: 0.5).isActive = true
    let controls = UIStackView(arrangedSubviews: [scale, opacity])
    controls.axis = .vertical
    controls.spacing = 8
    controls.isLayoutMarginsRelativeArrangement = true
    controls.directionalLayoutMargins = .init(top: 16, leading: 16, bottom: 12, trailing: 16)
    controls.layer.cornerRadius = ExampleStyle.cornerRadius
    controls.backgroundColor = .secondarySystemBackground
    let stack = UIStackView(arrangedSubviews: [
      row([title, UIView(), mode]), divider, row([heading, UIView(), previousButton, nextButton]),
      cards, page, row([caption, UIView(), play]), controls, sortButton,
    ])
    stack.translatesAutoresizingMaskIntoConstraints = false
    stack.axis = .vertical
    stack.alignment = .center
    stack.spacing = 10
    stack.setCustomSpacing(18, after: stack.arrangedSubviews[0])
    stack.setCustomSpacing(0, after: page)
    scroll.addSubview(stack)
    let safe = view.safeAreaLayoutGuide
    let content = scroll.contentLayoutGuide
    NSLayoutConstraint.activate([
      scroll.topAnchor.constraint(equalTo: safe.topAnchor),
      scroll.bottomAnchor.constraint(equalTo: safe.bottomAnchor),
      scroll.leadingAnchor.constraint(equalTo: safe.leadingAnchor),
      scroll.trailingAnchor.constraint(equalTo: safe.trailingAnchor),
      stack.topAnchor.constraint(
        equalTo: content.topAnchor, constant: ExampleStyle.topSpacing(for: traitCollection)),
      stack.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -20),
      stack.leadingAnchor.constraint(equalTo: content.leadingAnchor),
      stack.trailingAnchor.constraint(equalTo: content.trailingAnchor),
      stack.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor),
      height,
    ])
    for item in stack.arrangedSubviews {
      item.widthAnchor.constraint(
        equalTo: stack.widthAnchor, constant: item === cards ? 0 : -2 * ExampleStyle.margin
      )
      .isActive = true
    }
  }

  private func row(_ items: [UIView]) -> UIStackView {
    let row = UIStackView(arrangedSubviews: items)
    row.alignment = .center
    return row
  }

  private func installLayout(size: CGSize) {
    showingCards = false
    let index = current
    let enabled = mode.selectedSegmentIndex == 1
    sortButton.isEnabled = enabled && mode.isEnabled
    if enabled {
      cards.decelerationRate = .fast
      cards.collectionViewLayout = SlipperyFlowLayout(
        itemSize: size, minimumLineSpacing: ExampleStyle.cardSpacing, effects: selectedEffects)
    } else {
      let standard = UICollectionViewFlowLayout()
      standard.scrollDirection = .horizontal
      standard.itemSize = size
      standard.minimumLineSpacing = ExampleStyle.cardSpacing
      cards.collectionViewLayout = standard
      cards.decelerationRate = .normal
      let inset = (cards.bounds.width - size.width) / 2
      cards.contentInset = .init(top: 0, left: inset, bottom: 0, right: inset)
    }
    for control in [scale, opacity] {
      control.slider.isEnabled = enabled
      control.alpha = enabled ? 1 : 0.45
    }
    move(to: index, animated: false)
    showingCards = true
  }

  private var selectedEffects: SlipperyFlowLayout.Effects {
    .init(minimumScale: CGFloat(scale.slider.value), minimumOpacity: CGFloat(opacity.slider.value))
  }

  private func applyEffects() {
    layout?.effects = selectedEffects
  }

  private func showFocus(_ index: Int) {
    current = index
    let id = dataSource?.itemIdentifier(for: IndexPath(item: index, section: 0))
    let stay = id.flatMap { staysByID[$0] } ?? stays[index]
    caption.text = "\(stay.name) · \(index + 1) of \(stays.count)"
    previousButton.isEnabled = index > 0
    nextButton.isEnabled = index < stays.count - 1
    page.currentPage = index
  }

  private func go(to index: Int) {
    stopDemo()
    move(to: index, animated: !UIAccessibility.isReduceMotionEnabled)
  }

  private func move(to index: Int, animated: Bool) {
    guard stays.indices.contains(index) else { return }
    #if SLIPPERY_PROFILING
      if animated { probe.begin(to: index) }
    #endif
    if let layout {
      layout.scrollToItem(at: index, animated: animated)
    } else {
      cards.scrollToItem(
        at: IndexPath(item: index, section: 0), at: .centeredHorizontally, animated: animated)
    }
    if !animated { showFocus(index) }
  }

  func scrollViewDidScroll(_ scrollView: UIScrollView) {
    guard showingCards else { return }
    let center = CGPoint(x: cards.bounds.midX, y: cards.bounds.midY)
    if let index = layout?.focusedItemIndex ?? cards.indexPathForItem(at: center)?.item,
      current != index
    {
      showFocus(index)
    }
  }

  func scrollViewWillBeginDragging(_ scrollView: UIScrollView) { stopDemo() }

  func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
    go(to: indexPath.item)
  }

  #if SLIPPERY_PROFILING
    func scrollViewDidEndScrollingAnimation(_ scrollView: UIScrollView) {
      probe.end(at: current)
    }
  #endif

  #if DEBUG || SLIPPERY_PROFILING
    func preview(standard: Bool, autoplay: Bool) {
      loadViewIfNeeded()
      if standard {
        mode.selectedSegmentIndex = 0
        if showingCards { mode.sendActions(for: .valueChanged) }
      }
      if autoplay { play.sendActions(for: .touchUpInside) }
    }
  #endif

  private func toggleDemo() {
    guard demo == nil else {
      stopDemo()
      return
    }
    play.setTitle("Stop demo", for: .normal)
    demo = Task { [weak self] in
      var direction = 1
      while !Task.isCancelled {
        do { try await Task.sleep(nanoseconds: 1_100_000_000) } catch { return }
        guard let self else { return }
        if self.current == self.stays.count - 1 { direction = -1 }
        if self.current == 0 { direction = 1 }
        self.move(to: self.current + direction, animated: !UIAccessibility.isReduceMotionEnabled)
      }
    }
  }

  private func stopDemo() {
    demo?.cancel()
    demo = nil
    play.setTitle("Play demo", for: .normal)
  }
}
