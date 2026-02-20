![Swift](https://img.shields.io/badge/Swift-5.1+-orange) ![Platform](https://img.shields.io/badge/Platform-iOS%2011+-blue) ![SPM](https://img.shields.io/badge/SPM-compatible-brightgreen) ![License](https://img.shields.io/badge/License-MIT-lightgrey)

# Slippery

Custom `UICollectionViewFlowLayout` with scroll-based focus effects — scale, opacity, and center snapping.

> **Status**: Stable — feature complete. No active development needed.

## Features

- **Center Mode** — focused cell snaps to center with cropping or normal options
- **Custom Mode** — set focus position from first to fifth leading cell
- **Scale & Opacity** — configurable `minimumScaleFactor` and `minimumOpacityFactor`
- **Programmatic Scroll** — `scrollToItem` support for jumping to specific cells

## Requirements

- Swift 5.1+
- iOS 11+

## Installation

### Swift Package Manager

Add to your `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/ShawnBaek/Slippery.git", from: "1.0.0")
]
```

### CocoaPods

```ruby
pod 'Slippery'
```

### Storyboard Setup

![Guide](./Images/guide.png)

Drag a `UICollectionViewController` or `UICollectionView` into your view controller, then set the Collection View Flow Layout class to `SlipperyFlowLayout`.

## Center Mode

### Cropping

![Cropping mode](./Images/cropped.gif)

Crops the first and last cell at the edges.

```swift
highlightOption: .center(.cropping)
```

### Normal

![Normal mode](./Images/normal.gif)

First and last cell always positioned at center.

```swift
highlightOption: .center(.normal)
```

## Custom Mode

Set a specific focus position from leading: `.first`, `.second`, `.third`, `.fourth`, or `.fifth`.

```swift
highlightOption: .custom(.leading, .third)
```

## Scale and Opacity

```swift
self.collectionViewLayout.minimumOpacityFactor = 0.1
self.collectionViewLayout.minimumScaleFactor = 1.0  // 1.0 = no scaling
```

## Sample Projects

### Calendar View

![Calendar View](./Images/normal.gif)

```swift
func setupCollectionView() {
    self.collectionViewLayout = SlipperyFlowLayout.configureLayout(
        collectionView: self.calendarView,
        itemSize: CGSize(width: 120, height: 180),
        minimumLineSpacing: 10,
        highlightOption: .center(.cropping)
    )
    self.collectionViewLayout.scaleItems = true
    self.collectionViewLayout.invalidateLayout()
    self.calendarView.layoutIfNeeded()
}
```

### Slice Number View

![Slice Number View](./Images/slice.gif)

```swift
func setupCollectionView() {
    self.collectionViewLayout = SlipperyFlowLayout.configureLayout(
        collectionView: self.sliceView,
        itemSize: CGSize(width: 30, height: 180),
        minimumLineSpacing: 20,
        highlightOption: .custom(.leading, .third)
    )
    self.collectionViewLayout.invalidateLayout()
    self.sliceView.layoutIfNeeded()
}
```

### Photo Gallery

![Photo Gallery](./Images/photo.gif)

```swift
func setupCollectionView() {
    self.collectionViewLayout = SlipperyFlowLayout.configureLayout(
        collectionView: self.photoView,
        itemSize: CGSize(width: 150, height: 180),
        minimumLineSpacing: 20,
        highlightOption: .center(.normal)
    )
    self.collectionViewLayout.invalidateLayout()
    self.photoView.layoutIfNeeded()
}
```

## Programmatic Scroll

```swift
func scrollToItem(item: Int, animated: Bool) {
    let itemOffset = self.collectionViewLayout.updateOffset(item: item)
    self.calendarView.setContentOffset(CGPoint(x: itemOffset, y: 0), animated: true)
    self.calendarView.layoutIfNeeded()
}
```

## Acknowledgment

Inspired by [LGLinearFlow](https://github.com/lukagabric/LGLinearFlow).

## License

MIT License. See [LICENSE](LICENSE) for details.

## Author

Shawn Baek — [GitHub](https://github.com/ShawnBaek) · shawn@shawnbaek.com
