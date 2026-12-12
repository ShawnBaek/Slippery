<picture>
  <source media="(prefers-color-scheme: dark)" srcset="Images/cover-dark.png">
  <img src="Images/cover.png" width="936" alt="Slippery">
</picture>

**Bring one cell into focus as you scroll.** Slippery is a horizontal `UICollectionViewFlowLayout` for iOS. Keep your cells and data source. Pick where the next item should stop and how much its neighbors shrink or fade.

[Try the example](#try-the-example) · [Install](#install) · [Start with one row](#start-with-one-row) · [Diffable snapshots](#diffable-snapshots) · [API](#api) · [How it works](#how-it-works)

## Try the example

<p align="center">
  <picture>
    <source media="(prefers-reduced-motion: reduce)" srcset="Images/stays.jpg">
    <img src="Images/stays.gif" width="548" alt="A fast flick moves through five stays. The page indicator follows the cards as the row slows and snaps to the A-frame in Japan.">
  </picture>
</p>

```swift
SlipperyFlowLayout.install(
    on: collectionView,
    itemSize: CGSize(width: 240, height: collectionView.bounds.height),
    spacing: 10,
    effects: .init(minimumScale: 0.82, minimumOpacity: 0.46)
)
```

Open [Slippery.xcodeproj](Example/Slippery.xcodeproj), choose **Slippery-Example** and run it on an iPhone or iPad simulator. The project uses the local package and bundles all five photos.

1. In **Stays**, flick across the row. One swipe can skip several cards. Watch the page indicator follow the movement as the row slows and a card snaps to the center. Switch to **Standard** to compare.
2. Tap **Play demo** to step through the cards one at a time. Set **Minimum scale** to 1 to see the fade on its own. Set both sliders to 1 to keep just the snap.
3. Stop on **Cedar A-frame** and tap **Sort by price** below the sliders. The caption changes from 5 of 5 to 2 of 5. The same home stays in focus. Tap **Restore original order** to reverse it.
4. Try **Dates** to center a day, or **Numbers** to keep the selected value in the third slot from the left.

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

Upgrading from 1.x? See [Updating existing code](#updating-existing-code).

## Start with one row

Use a collection view with one section of equal-sized cells. Install the layout once the view has a size. Keep your existing delegate and data source.

```swift
import Slippery
import UIKit

// Inside your view controller
private var layout: SlipperyFlowLayout?

override func viewDidLayoutSubviews() {
    super.viewDidLayoutSubviews()
    guard layout == nil, collectionView.bounds.height > 0 else { return }

    layout = SlipperyFlowLayout.install(
        on: collectionView,
        itemSize: CGSize(width: 240, height: collectionView.bounds.height),
        spacing: 10,
        effects: .init(minimumScale: 0.82, minimumOpacity: 0.46)
    )
}
```

With at least three items loaded, run this from a button action. The third card should land in the center at full size.

```swift
layout?.scrollToItem(at: 2, animated: false)
assert(layout?.focusedItemIndex == 2)
```

To follow a drag, read the same index in your existing scroll view delegate.

```swift
func scrollViewDidScroll(_ scrollView: UIScrollView) {
    guard let index = layout?.focusedItemIndex else { return }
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

Pass `focus:` to `install(on:itemSize:spacing:focus:effects:)`. Item indices start at zero. Slots start at `.first`.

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

For a 240-point cell with 10 points of spacing, the distance between centers is 250 points. Halfway through a swipe, both cards are 125 points from the focus. With the settings above, both draw at **91% scale and 73% opacity**. The layout applies those values to copies of UIKit’s attributes. Your cell never needs to reset a transform on reuse.

[StayCell](Example/Slippery/StayCell.swift) prepares each photo asynchronously and cancels pending work on reuse. Scrolling and snapping stay synchronous.

[Design decisions and trade-offs](Docs/Architecture.md) · [Profile a scroll](Docs/Architecture.md#reproduce-a-scroll-in-instruments) · [Example styles](Example/Slippery/ExampleStyle.swift)

### Updating existing code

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

Built by [Shawn Baek](https://github.com/ShawnBaek). Inspired by [LGLinearFlow](https://github.com/lukagabric/LGLinearFlow). The example uses fictional stays and AI-generated images. The GIF illustrates a fast flick using cards from the iPad mini simulator and Slippery’s layout math. Its timing is simulated.

[MIT License](LICENSE)
