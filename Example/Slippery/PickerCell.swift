import UIKit

final class PickerCell: UICollectionViewCell {

  private let titleLabel = UILabel()
  private let detailLabel = UILabel()

  override init(frame: CGRect) {
    super.init(frame: frame)

    contentView.backgroundColor = .secondarySystemBackground
    contentView.layer.cornerRadius = ExampleStyle.cornerRadius
    contentView.layer.cornerCurve = .continuous
    contentView.clipsToBounds = true

    titleLabel.font = .preferredFont(forTextStyle: .title2)
    titleLabel.adjustsFontForContentSizeCategory = true
    titleLabel.textAlignment = .center
    titleLabel.textColor = .label

    detailLabel.font = .preferredFont(forTextStyle: .caption1)
    detailLabel.adjustsFontForContentSizeCategory = true
    detailLabel.textAlignment = .center
    detailLabel.textColor = .secondaryLabel

    let stack = UIStackView(arrangedSubviews: [titleLabel, detailLabel])
    stack.axis = .vertical
    stack.spacing = 6
    stack.alignment = .center
    stack.translatesAutoresizingMaskIntoConstraints = false
    contentView.addSubview(stack)
    NSLayoutConstraint.activate([
      stack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 12),
      stack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -12),
      stack.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
    ])
  }

  required init?(coder: NSCoder) {
    nil
  }

  override func prepareForReuse() {
    super.prepareForReuse()
    titleLabel.text = nil
    detailLabel.text = nil
  }

  func configure(with item: PickerItem, isFocused: Bool) {
    titleLabel.text = item.title
    detailLabel.text = item.detail
    contentView.backgroundColor = isFocused ? .label : .secondarySystemBackground
    titleLabel.textColor = isFocused ? .systemBackground : .label
    detailLabel.textColor = isFocused ? .systemBackground.withAlphaComponent(0.72) : .secondaryLabel
    isAccessibilityElement = true
    accessibilityLabel = "\(item.title), \(item.detail)"
    accessibilityTraits = isFocused ? [.button, .selected] : .button
  }
}
