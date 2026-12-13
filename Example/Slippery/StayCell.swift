import UIKit

final class StayCell: UICollectionViewCell {
  private let photo = UIImageView()
  private let name = UILabel()
  private let rating = UILabel()
  private let location = UILabel()
  private let price = UILabel()
  private let favorite = UIButton(type: .system)
  private var preparation: Task<Void, Never>?
  private var toggleFavorite: (() -> Void)?

  override init(frame: CGRect) {
    super.init(frame: frame)
    photo.contentMode = .scaleAspectFill
    photo.clipsToBounds = true
    photo.backgroundColor = .secondarySystemBackground
    photo.layer.cornerRadius = ExampleStyle.cornerRadius
    photo.layer.cornerCurve = .continuous
    name.font = .preferredFont(forTextStyle: .headline)
    rating.font = .preferredFont(forTextStyle: .subheadline)
    rating.textAlignment = .right
    rating.setContentCompressionResistancePriority(.required, for: .horizontal)
    location.font = .preferredFont(forTextStyle: .subheadline)
    location.textColor = .secondaryLabel
    price.font = .preferredFont(forTextStyle: .subheadline)
    for label in [name, rating, location, price] {
      label.adjustsFontForContentSizeCategory = true
      label.numberOfLines = 0
    }
    let headline = UIStackView(arrangedSubviews: [name, rating])
    headline.spacing = 6
    headline.alignment = .firstBaseline
    let stack = UIStackView(arrangedSubviews: [photo, headline, location, price])
    stack.axis = .vertical
    stack.spacing = 3
    stack.setCustomSpacing(12, after: photo)
    stack.setCustomSpacing(7, after: location)
    stack.translatesAutoresizingMaskIntoConstraints = false
    contentView.addSubview(stack)

    favorite.tintColor = .white
    favorite.backgroundColor = .black.withAlphaComponent(0.36)
    favorite.layer.cornerRadius = 22
    favorite.translatesAutoresizingMaskIntoConstraints = false
    contentView.addSubview(favorite)
    favorite.addAction(UIAction { [weak self] _ in self?.toggleFavorite?() }, for: .touchUpInside)

    NSLayoutConstraint.activate([
      stack.topAnchor.constraint(equalTo: contentView.topAnchor),
      stack.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),
      stack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
      stack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
      favorite.topAnchor.constraint(equalTo: photo.topAnchor, constant: 10),
      favorite.trailingAnchor.constraint(equalTo: photo.trailingAnchor, constant: -10),
      favorite.widthAnchor.constraint(equalToConstant: 44),
      favorite.heightAnchor.constraint(equalTo: favorite.widthAnchor),
    ])
    photo.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
    photo.setContentHuggingPriority(.init(200), for: .vertical)
  }

  required init?(coder: NSCoder) { nil }

  override func prepareForReuse() {
    super.prepareForReuse()
    preparation?.cancel()
    photo.image = nil
    toggleFavorite = nil
  }

  func configure(with stay: Stay, saved: Bool, onToggle: @escaping () -> Void) {
    name.text = stay.name
    location.text = stay.location
    rating.text = "★ " + stay.rating
    rating.accessibilityLabel = stay.rating + " out of 5 stars"
    price.text = "$\(stay.nightlyRate) / night"
    toggleFavorite = onToggle
    favorite.setImage(UIImage(systemName: saved ? "heart.fill" : "heart"), for: .normal)
    favorite.accessibilityLabel = (saved ? "Unsave " : "Save ") + stay.name

    preparation?.cancel()
    // Show the bundled photo immediately, including during a fast flick.
    let image = UIImage(named: stay.imageName)
    photo.image = image
    guard let image else { return }
    preparation = Task { [weak self] in
      let prepared = await image.byPreparingForDisplay()
      guard !Task.isCancelled else { return }
      self?.photo.image = prepared ?? image
    }
  }
}
