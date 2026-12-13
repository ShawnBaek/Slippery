<picture>
  <source media="(prefers-color-scheme: dark)" srcset="Images/cover-dark.png">
  <img src="Images/cover.png" width="936" alt="Slippery">
</picture>

**Choose where a cell comes into focus.** Center a photo or keep the second item from the left highlighted as you scroll. A fast flick can cross several items before the row snaps into place.

Slippery is a horizontal `UICollectionViewFlowLayout`. Keep your cells, data source and delegate.

[Try the example](#try-the-example) · [Install](#install) · [Start with one row](#start-with-one-row) · [Off-center focus](#off-center-focus) · [Diffable snapshots](#diffable-snapshots) · [API](#api) · [How it works](#how-it-works)

The initializer examples below use `master`. For **2.0.0**, use [the released examples](https://github.com/ShawnBaek/Slippery/tree/2.0.0#readme) or the [setup helper](#updating-existing-code).

## Try the example

### Flick through several cards

<p align="center">
  <picture>
    <source media="(prefers-reduced-motion: reduce)" srcset="Images/stays.jpg">
    <img src="Images/stays.gif" width="548" alt="One flick takes the row from Desert hideaway to Cedar A-frame. A second flick returns to the first stay. The page indicator follows both swipes.">
  </picture>
</p>

```swift
let layout = SlipperyFlowLayout(
    itemSize: CGSize(width: 240, height: 320),
    minimumLineSpacing: 10,
    effects: .init(minimumScale: 0.82, minimumOpacity: 0.46)
)
let collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
collectionView.decelerationRate = .fast
```

### Highlight a specific position

<p align="center">
  <picture>
    <source media="(prefers-reduced-motion: reduce)" srcset="Images/position.png">
    <img src="Images/position.gif" width="548" alt="The second slot stays highlighted as the row scrolls from 8 to 16. The highlight moves to the center and back with 16 selected, then the row scrolls back to 8.">
  </picture>
</p>

In **Numbers**, choose **Second** and flick left. The underline stays in the second slot as the numbers fly past. Once the row stops, tap **Center**, then **Second**. The same number moves with the underline.

```swift
let layout = SlipperyFlowLayout(
    itemSize: CGSize(width: 56, height: 80),
    minimumLineSpacing: 10,
    focus: .leading(.second)
)
collectionView.collectionViewLayout = layout
collectionView.decelerationRate = .fast
// Once the row has a size and data, focus the eighth item.
layout.scrollToItem(at: 7, animated: false)
```

[Start with a collection view](#start-with-one-row) · [Change the highlighted position](#off-center-focus)

### Run the sample app

Open [Slippery.xcodeproj](Example/Slippery.xcodeproj), choose **Slippery-Example** and run it on an iPhone or iPad simulator. The project uses the local package and bundles all five photos.

1. In **Stays**, flick across the row. One swipe can skip several cards. Watch the page indicator follow the movement as the row slows and a card snaps to the center. Switch to **Standard** to compare.
2. Tap **Play demo** to step through the cards one at a time. Set **Minimum scale** to 1 to see the fade on its own. Set both sliders to 1 to keep just the snap.
3. Stop on **Cedar A-frame** and tap **Sort by price** below the sliders. The caption changes from 5 of 5 to 2 of 5. The same home stays in focus. Tap **Restore original order** to reverse it.
4. In **Numbers**, switch between **First**, **Second**, **Third** and **Center**. The same number stays highlighted. Swipe or tap another number to move it to the underline. **Dates** shows a centered calendar.

[Stays source](Example/Slippery/StaysViewController.swift) · [Dates and Numbers source](Example/Slippery/PickerViewController.swift)

## Install

Swift 6 · iOS 15+ · UIKit · No third-party dependencies

In Xcode, choose **File → Add Package Dependencies** and paste the repository URL.

```text
https://github.com/ShawnBaek/Slippery.git
```

Choose **Up to Next Major Version** starting at `2.0.0` and add **Slippery** to your app target.

If you use `Package.swift`, add the package and link the product to your target.

```swift
// Package dependencies
.package(url: "https://github.com/ShawnBaek/Slippery.git", from: "2.0.0")

// Target dependencies
.product(name: "Slippery", package: "Slippery")
```

To try the initializer before the next release, choose **Branch → master** in Xcode or use `.package(url: "https://github.com/ShawnBaek/Slippery.git", branch: "master")` instead of the version requirement.

Upgrading from 1.x? See [Updating existing code](#updating-existing-code).

## Start with one row

### With an existing collection view

Keep your cells, data source and delegate. Give the collection view one section of equal-sized cells. Leave `isPagingEnabled` off so Slippery can snap by the distance between cells.

```swift
import Slippery
import UIKit

// In viewDidLoad(), for a row that is 80 points high.
collectionView.collectionViewLayout = SlipperyFlowLayout(
    itemSize: CGSize(width: 56, height: 80),
    minimumLineSpacing: 10,
    focus: .leading(.second)
)
collectionView.decelerationRate = .fast
```

Choose the deceleration rate on the collection view. If the cell size depends on the available width, calculate it in `viewDidLayoutSubviews()` as [Numbers](Example/Slippery/PickerViewController.swift) does.

### From scratch

Pass the layout directly to `UICollectionView(frame:collectionViewLayout:)`, register your cell and apply a snapshot.

<details>
<summary>Copy a complete view controller with a diffable data source</summary>

```swift
import Slippery
import UIKit

final class NumberPickerViewController: UIViewController {
  private var layout = SlipperyFlowLayout(
    itemSize: CGSize(width: 56, height: 80),
    minimumLineSpacing: 10,
    focus: .leading(.second)
  )
  private lazy var numbers = UICollectionView(frame: .zero, collectionViewLayout: layout)
  private var source: UICollectionViewDiffableDataSource<Int, Int>?
  private var didSetInitialFocus = false

  override func viewDidLoad() {
    super.viewDidLoad()
    view.backgroundColor = .systemBackground
    numbers.translatesAutoresizingMaskIntoConstraints = false
    numbers.decelerationRate = .fast
    numbers.showsHorizontalScrollIndicator = false
    numbers.contentInsetAdjustmentBehavior = .never
    view.addSubview(numbers)
    NSLayoutConstraint.activate([
      numbers.leadingAnchor.constraint(equalTo: view.layoutMarginsGuide.leadingAnchor),
      numbers.trailingAnchor.constraint(equalTo: view.layoutMarginsGuide.trailingAnchor),
      numbers.centerYAnchor.constraint(equalTo: view.centerYAnchor),
      numbers.heightAnchor.constraint(equalToConstant: 80),
    ])

    let cell = UICollectionView.CellRegistration<UICollectionViewCell, Int> { cell, _, number in
      var content = UIListContentConfiguration.cell()
      content.directionalLayoutMargins = .zero
      content.text = String(number)
      content.textProperties.alignment = .center
      cell.contentConfiguration = content
      cell.backgroundColor = .secondarySystemBackground
      cell.layer.cornerRadius = 14
    }
    source = UICollectionViewDiffableDataSource<Int, Int>(collectionView: numbers) {
      view, path, number in
      view.dequeueConfiguredReusableCell(using: cell, for: path, item: number)
    }
    var snapshot = NSDiffableDataSourceSnapshot<Int, Int>()
    snapshot.appendSections([0])
    snapshot.appendItems(Array(1...24))
    source?.apply(snapshot, animatingDifferences: false)
  }

  override func viewDidLayoutSubviews() {
    super.viewDidLayoutSubviews()
    guard !didSetInitialFocus, numbers.bounds.width > 0, numbers.numberOfSections > 0,
      numbers.numberOfItems(inSection: 0) > 7
    else { return }
    didSetInitialFocus = true
    layout.scrollToItem(at: 7, animated: false)
  }

  func setFocus(_ focus: SlipperyFlowLayout.Focus) {
    let index = layout.focusedItemIndex
    let next = SlipperyFlowLayout(
      itemSize: layout.itemSize, minimumLineSpacing: layout.minimumLineSpacing,
      focus: focus, effects: layout.effects
    )
    numbers.collectionViewLayout = next
    layout = next
    if let index {
      next.scrollToItem(at: index, animated: false)
    }
  }
}
```

</details>

Present `NumberPickerViewController()`. You should see **8 in the second slot** at full size. Swipe left to bring a higher number into that slot. The [sample app](Example/Slippery/PickerViewController.swift) adds a position control, an underline and a custom cell.

## Off-center focus

**The slot is a place on screen. The index is a position in your data.** With `.leading(.second)`, the highlight sits in the second slot. With `scrollToItem(at: 7)`, the eighth item moves there. The first and last items can reach the same slot.

For 56-point cells with a 10-point gap, the first cell center is 28 points from the left edge. Each step adds 66 points. The second slot is at **94 points** regardless of the width of the collection view.

To switch positions without losing your place, save the focused index before installing the next layout. This is the `setFocus` method from the example above.

```swift
func setFocus(_ focus: SlipperyFlowLayout.Focus) {
  let index = layout.focusedItemIndex
  let next = SlipperyFlowLayout(
    itemSize: layout.itemSize, minimumLineSpacing: layout.minimumLineSpacing,
    focus: focus, effects: layout.effects
  )
  numbers.collectionViewLayout = next
  layout = next
  if let index {
    next.scrollToItem(at: index, animated: false)
  }
}
```

Call `setFocus(.centered)` or `setFocus(.leading(.second))` from a button action. Slippery handles scale, opacity and snapping. Your app decides how to draw the highlight and whether to select a cell.

To follow a drag in your existing delegate, read the index whenever the scroll position changes.

```swift
func scrollViewDidScroll(_ scrollView: UIScrollView) {
    guard let index = layout.focusedItemIndex else { return }
    pageControl.currentPage = index
}
```

## Diffable snapshots

Use your existing `UICollectionViewDiffableDataSource`. Give each model a stable ID so a change to its title, price or position keeps its identity. For a single section, add `preservingFocusIn:` to the async snapshot call.

```swift
@MainActor
func updateHomes(
    _ ids: [String],
    source: UICollectionViewDiffableDataSource<Int, String>,
    layout: SlipperyFlowLayout
) async {
    var snapshot = NSDiffableDataSourceSnapshot<Int, String>()
    snapshot.appendSections([0])
    snapshot.appendItems(ids)
    await source.apply(snapshot, animatingDifferences: true, preservingFocusIn: layout)
}
```

The [snapshot helper](Sources/Slippery/DiffableDataSource.swift) looks up the old item by ID after the update. If it was removed, it uses the old position or the last available stop. An empty snapshot clears focus. Await each update before starting the next. For a content-only change, use `snapshot.reconfigureItems([id])` and the usual UIKit `apply`, as the heart button does in [Stays](Example/Slippery/StaysViewController.swift).

## API

Pass `focus:` to `SlipperyFlowLayout(itemSize:minimumLineSpacing:focus:effects:)`. Item indices start at zero. Slots start at `.first`.

| Focus | Where the row stops |
| --- | --- |
| `.centered` (default) | Every item can reach the center, including the first and last. |
| `.cropped` | The second and penultimate items are the end stops. With fewer than three items, every item can reach the center. |
| `.leading(.third)` | The selected item stops in the third slot. Choose `.first` through `.fifth` and a size that fits the slot on screen. |

| Member | What it does |
| --- | --- |
| `effects` | Reuse a pair of settings across screens. Assign `.none` to turn off both effects and keep snapping. |
| `minimumScale`, `minimumOpacity` | Set each effect independently from 0 to 1. Both default to 0.5. |
| `focusedItemIndex` | Read the nearest item while scrolling. An empty row returns `nil`. |
| `scrollToItem(at:animated:)` | Move to an item. Invalid indices are ignored. Cropped rows use the closest available stop. |
| `contentOffset(forItemAt:)` | Get the ideal offset without moving the view or clamping the index. |

## How it works

<p align="center">
  <img src="Images/architecture.svg" width="600" alt="High-level design. The app supplies cells. UICollectionView handles gestures and asks SlipperyFlowLayout for attributes and a stop. CarouselGeometry calculates positions and Effects supplies visual settings.">
</p>

[SlipperyFlowLayout](Sources/Slippery/Slippery.swift) handles UIKit callbacks on the main actor. [CarouselGeometry](Sources/Slippery/CarouselGeometry.swift) calculates distances, insets and snap positions. The layout uses the same focus point for drawing, reporting the index and ending a drag.

### Follow one swipe in Numbers

| Component | Input | Result |
| --- | --- | --- |
| [`PickerViewController.installLayoutIfNeeded()`](Example/Slippery/PickerViewController.swift) | The selected slot and the row width | Installs `SlipperyFlowLayout` and restores the focused item. |
| [`CarouselGeometry.anchor`](Sources/Slippery/CarouselGeometry.swift#L10-L17) | Focus, cell width and spacing | One horizontal position in the viewport. |
| [`SlipperyFlowLayout.styledAttributes`](Sources/Slippery/Slippery.swift) | The distance from a cell to the anchor | Applies scale and opacity to a copy of the cell’s layout attributes. |
| [`PickerViewController.scrollViewDidScroll`](Example/Slippery/PickerViewController.swift) | `focusedItemIndex` as the row moves | Updates the caption and tells [`PickerCell`](Example/Slippery/PickerCell.swift) which number to highlight. |
| [`CarouselGeometry.target`](Sources/Slippery/CarouselGeometry.swift#L47-L54) | UIKit’s proposed offset, the current offset, velocity and item count | Returns the snap position through `targetContentOffset`. |

### How the cards scale in Stays

For a 240-point cell with 10 points of spacing, the distance between centers is 250 points. Halfway through a swipe, both cards are 125 points from the focus. With the settings above, both draw at **91% scale and 73% opacity**. The layout applies those values to copies of UIKit’s attributes. Your cell never needs to reset a transform on reuse.

[StayCell](Example/Slippery/StayCell.swift) shows the bundled photo immediately, prepares it asynchronously for display and cancels pending work on reuse. Scrolling and snapping stay synchronous.

[Design decisions and trade-offs](Docs/Architecture.md) · [Profile a scroll](Docs/Architecture.md#reproduce-a-scroll-in-instruments) · [Example styles](Example/Slippery/ExampleStyle.swift)

### Updating existing code

In **2.0.0** and on `master`, this helper assigns the layout and sets `decelerationRate` to `.fast` in one call.

```swift
let layout = SlipperyFlowLayout.install(
    on: collectionView,
    itemSize: CGSize(width: 56, height: 80),
    spacing: 10,
    focus: .leading(.second)
)
```

The original entry points are still available. When migrating, choose a focus in the layout and pass the item index directly.

| Original | Current |
| --- | --- |
| `configureLayout(collectionView:itemSize:minimumLineSpacing:highlightOption:)` | `install(on:itemSize:spacing:focus:effects:)` |
| `.center(.normal)` / `.center(.cropping)` | `.centered` / `.cropped` |
| `.custom(.leading, .third)` | `.leading(.third)` |
| `minimumScaleFactor` / `minimumOpacityFactor` | `minimumScale` / `minimumOpacity` |
| `updateOffset(item:)` and manual offset math | `scrollToItem(at:animated:)` with a zero-based item index |

## Tests

Run **Product → Test** in the example scheme. The [layout tests](Tests/SlipperyTests/SlipperyTests.swift) cover snapping in both directions, focus after resizing, short and empty rows, interpolation, snapshot insertion, reordering, deletion, repopulation and the original API.

## Credits

Built by [Shawn Baek](https://github.com/ShawnBaek). Inspired by [LGLinearFlow](https://github.com/lukagabric/LGLinearFlow). The example uses fictional stays and AI-generated images. Both GIFs are screen recordings of the example app running in the iPad mini simulator. XCTest performed the taps and swipes.

[MIT License](LICENSE)
