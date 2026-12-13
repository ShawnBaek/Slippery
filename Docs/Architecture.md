# How Slippery decides where to stop

[Run the example](../README.md#try-the-example) · [Public API](../README.md#api) · [Tests](../Tests/SlipperyTests/SlipperyTests.swift)

I wanted the same layout to work for a row of homes, a calendar and a number picker. The cells have very little in common. What they share is a point in the viewport where an item should come to rest.

## High-level design

![The app supplies data to UIKit. SlipperyFlowLayout answers layout queries using CarouselGeometry and Effects.](../Images/architecture.svg)

## Who owns what?

- **[The app](../Example/Slippery/StaysViewController.swift)** owns item identity, saved homes and navigation. You can keep your existing data source and delegate.
- **[ExampleStyle](../Example/Slippery/ExampleStyle.swift)** defines card size, margins, corners, spacing and the default pair of effects. Restyling Stays leaves the SDK defaults alone.
- **[SlipperyFlowLayout](../Sources/Slippery/Slippery.swift)** translates the focus rule into UIKit insets, offsets and layout attributes. Subclassing a flow layout leaves cell reuse, gestures and scrolling to UIKit.
- **[CarouselGeometry](../Sources/Slippery/CarouselGeometry.swift)** calculates distances and stops. The same calculation drives snapping, appearance and the page indicator.
- **[StayCell](../Example/Slippery/StayCell.swift)** owns image preparation. A reused cell may represent a different home before the previous image is ready.

## Why a layout subclass and two values?

A carousel view would need a second API for data, taps and reuse. A delegate proxy would have to forward callbacks to the app. A flow layout plugs into the collection view’s existing lifecycle.

The two decisions that vary independently are where an item stops and how it looks. `Focus` is a closed set of positioning rules. The compiler checks each switch when a rule changes. `Effects` is a value you can share across screens. Both fit in one call. Adding a custom rule requires changing the library, a trade-off that keeps the public API small.

## Follow one swipe

This is the path through the source. UIKit can request attributes more than once in a frame.

1. **Setup.** The initializer configures horizontal scrolling. The app passes the layout to UIKit and chooses the deceleration rate. The `install` helper combines assignment with fast deceleration. `synchronizeGeometry()` calculates the horizontal insets. On a size change it translates the previous nearest index into the new coordinate system. It records the new geometry before setting insets because UIKit can call back into invalidation.
2. **Drag.** As the bounds change, the layout invalidates. `layoutAttributesForElements(in:)` asks the superclass for attributes in the requested rectangle. `styledAttributes` copies each cell’s attributes and applies the scale and opacity. The same rule applies to individual item queries.
3. **Report focus.** `focusedItemIndex` rounds the viewport position to the nearest index and bounds it to the data. The example changes the caption when this index changes. A focused item is independent of UIKit selection and of the saved homes.
4. **Release.** UIKit proposes an offset. `target(proposed:current:velocity:count:)` rounds it to a stop. If that would move against the flick, it corrects by one step. It then clamps the result to the allowed stops. A fast flick can cross several items.
5. **Move from code.** `scrollToItem(at:animated:)` checks the index and applies the same stop limits. This path has no drag velocity. It is the path used by **Play demo**.

## Follow a snapshot

The [diffable data source extension](../Sources/Slippery/DiffableDataSource.swift) adds a single async operation. It does not retain a snapshot or mirror UIKit’s data. The table shows the price sort in [Stays](../Example/Slippery/StaysViewController.swift).

| Moment | IDs in display order | Focus |
| --- | --- | --- |
| Before applying | canyon, aegean, fjord, ubud, **cedar** | Index 4 |
| After sorting by price | ubud, **cedar**, fjord, canyon, aegean | Index 1 |

1. Read `focusedItemIndex` and ask the data source for the current identifier. The sample uses the immutable `Stay.ID`. Price and favorite state can change independently.
2. Await UIKit’s snapshot update. When it finishes, look up the identifier’s **new** index path. A deleted identifier falls back to the nearest valid position. Empty data has no focus.
3. Move to the resolved stop without a second animation. A cropped row still observes its edge rules. Restoration is skipped for a cancelled task, a detached layout, a different data source, multiple sections, a drag or active deceleration. The snapshot itself may already have been applied.

The caller sequences updates. Main-actor isolation protects UIKit access, but an `await` allows other events to run. The example stops autoplay and disables the sort and mode controls during the update. The helper guarantees no continuity of intermediate animation frames. It restores the final position when the above conditions hold.

## Check the math

For a 360-point viewport, 240-point cells and a 10-point gap, the centers are 250 points apart. The focus is at x = 180 in the viewport.

| Index | Cell center in content | Offset to center it | Cell center on screen |
| --- | ---: | ---: | ---: |
| 0 | 120 | −60 | 180 |
| 1 | 370 | 190 | 180 |
| 2 | 620 | 440 | 180 |

Subtract the offset from the content coordinate to get the screen coordinate. At offset 65, the first two centers are at 55 and 305. Both are 125 points away from focus. Both cards therefore get half of the transition.

```text
stride   = itemWidth + spacing
progress = min(1, abs(cellCenter - contentOffset - anchor) / stride)
value    = 1 + progress × (minimum - 1)
```

Changing `Focus` changes the anchor or the allowed stops. Changing `Effects` changes only the last line. This is why `.none` can keep snapping intact.

## Use it in a design system

Keep reusable effects in the app’s style definitions. Choose motion and contrast settings where you have access to your app’s preferences. You can update an installed layout without rebuilding cells.

```swift
let cards = SlipperyFlowLayout.Effects(minimumScale: 0.82, minimumOpacity: 0.46)
layout.effects = UIAccessibility.isReduceMotionEnabled ? .none : cards
layout.scrollToItem(at: 2, animated: !UIAccessibility.isReduceMotionEnabled)
```

`Effects` is an immutable value. Assigning it updates both settings together. A single slider can still use `minimumScale` or `minimumOpacity`. The original factor properties forward to that same state.

**Naming.** The verbs `install` and `scrollToItem` change the UI. `contentOffset(forItemAt:)` computes a point. `focusedItemIndex` reads state. An index refers to data and starts at zero. A position such as `.third` describes a slot on screen. With a third-slot anchor and zero offset, data index 2 occupies that slot.

## Reproduce a scroll in Instruments

Use the **Slippery-Example** scheme and profile a Release build. Both modes use the same five local photos. Start at Fjord cabin, tap **Play demo**, let the images warm up and compare a complete round trip. The demo visits indices 2 → 3 → 4 → 3 → 2 → 1 → 0 → 1 → 2, requesting a move every 1.1 seconds.

1. Record **Time Profiler** with the same device, appearance and window size in each run. Keep Reduce Motion off for this comparison.
2. Select **Standard**, play the demo and inspect the process CPU samples during UIKit’s scrolling intervals. Repeat with **Slippery**. Check the sample count before interpreting individual call stacks.
3. Look at the time spent preparing cells, calculating attributes and updating controls separately. A transition includes UIKit work and the example’s own code. A programmed scroll exercises layout and presentation. To measure snapping, record a drag and release as a separate interaction.
4. Check presentation hitches with **Animation Hitches** on a supported device. Simulator callback timing alone cannot tell you which frames reached the screen.

For repeatable launches, set the example target’s **Active Compilation Conditions** to include `SLIPPERY_PROFILING` for a local profiling build. Set the scheme’s `SLIPPERY_PREVIEW` environment variable to `play-standard` or `play`. The [example probe](../Example/Slippery/ScrollProbe.swift) marks each move as `Scroll` in Points of Interest and prints the target index, resulting index and display-link timestamp gaps in milliseconds. A result of −1 marks an interrupted move. The SDK and ordinary Release builds contain no probe.

## Where the design stops

- **One equal-sized row in one section.** A fixed stride makes offset, index and target calculations constant time. The extra styling pass is linear in the number of attributes UIKit returns. This describes Slippery’s work, not the total cost of UIKit, drawing or image decoding.
- **One owner of horizontal insets.** Use a view constrained to the safe area and set `contentInsetAdjustmentBehavior = .never` if UIKit would add horizontal safe-area insets. Avoid horizontal section insets and delegate overrides that change the stride. Leading slots currently count from the left.
- **Index versus identity.** A width change can preserve an index. A reordered snapshot can put a different model there. Use the snapshot helper when the same model should stay in focus.
- **Async boundary.** UIKit asks for attributes synchronously. The layout has no tasks, timers or image cache. The example prepares images with `byPreparingForDisplay()` and checks cancellation after the await. The demo task stops on drag, manual navigation or leaving the screen.
- **Variable widths.** Supporting them would require tracking measured centers and looking up the nearest one. A fixed stride would give incorrect results. The current API deliberately expects equal widths.
