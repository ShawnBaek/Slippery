import UIKit

final class LayoutControl: UIStackView {
  let slider = UISlider()

  init(title: String, value: Float) {
    super.init(frame: .zero)
    axis = .vertical
    let label = UILabel()
    label.text = title
    label.font = .preferredFont(forTextStyle: .subheadline)
    label.adjustsFontForContentSizeCategory = true
    label.numberOfLines = 0
    let number = UILabel()
    number.font = .monospacedDigitSystemFont(ofSize: 14, weight: .medium)
    number.textAlignment = .right
    number.setContentCompressionResistancePriority(.required, for: .horizontal)
    let header = UIStackView(arrangedSubviews: [label, number])
    header.spacing = 12
    addArrangedSubview(header)
    addArrangedSubview(slider)
    slider.value = value
    slider.accessibilityLabel = title
    func display(_ value: Float) {
      number.text = value.formatted(.number.precision(.fractionLength(2)))
    }
    display(value)
    slider.addAction(
      UIAction { [weak slider] _ in display(slider?.value ?? 0) }, for: .valueChanged)
  }

  required init(coder: NSCoder) { fatalError("Use init(title:value:)") }
}
