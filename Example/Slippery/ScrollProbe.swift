#if SLIPPERY_PROFILING
  import UIKit
  import os

  /// Compiled only for an opt-in Instruments run of the example.
  /// Callback intervals describe main-run-loop delivery, not GPU presentation.
  @MainActor
  final class ScrollProbe {
    private let poster = OSSignposter(
      subsystem: "com.shawnbaek.Slippery.Example", category: .pointsOfInterest)
    private var interval: OSSignpostIntervalState?
    private var link: CADisplayLink?
    private var previous: CFTimeInterval?
    private var gaps: [Double] = []
    private var target = 0

    func begin(to index: Int) {
      end(at: nil)
      target = index
      previous = nil
      gaps.removeAll(keepingCapacity: true)
      interval = poster.beginInterval("Scroll", id: poster.makeSignpostID(), "Item \(index)")
      let link = CADisplayLink(target: self, selector: #selector(sample))
      link.add(to: .main, forMode: .common)
      self.link = link
    }

    @objc private func sample(_ sender: CADisplayLink) {
      if let previous { gaps.append((sender.timestamp - previous) * 1000) }
      previous = sender.timestamp
    }

    func end(at index: Int?) {
      guard let interval else { return }
      link?.invalidate()
      link = nil
      poster.endInterval("Scroll", interval)
      self.interval = nil
      let line = "SCROLL \(target) \(index ?? -1) \(gaps)\n"
      FileHandle.standardOutput.write(Data(line.utf8))
    }
  }
#endif
