import Slippery
import UIKit

/// Shared decisions for the sample app. Clients supply their own colors, fonts and spacing.
enum ExampleStyle {
  static let margin: CGFloat = 20
  static let cornerRadius: CGFloat = 20
  static let cardSpacing: CGFloat = 10
  static let stayEffects = SlipperyFlowLayout.Effects(minimumScale: 0.82, minimumOpacity: 0.46)

  @MainActor
  static func cardSize(width: CGFloat, traits: UITraitCollection) -> CGSize {
    let cardWidth = min(360, floor(width * 0.66))
    let textHeight = UIFontMetrics(forTextStyle: .body).scaledValue(for: 92, compatibleWith: traits)
    return CGSize(width: cardWidth, height: cardWidth + ceil(textHeight))
  }

  @MainActor
  static func topSpacing(for traits: UITraitCollection) -> CGFloat {
    // A narrow iPad window has title-bar controls above the first row.
    traits.userInterfaceIdiom == .pad && traits.horizontalSizeClass == .compact ? 44 : 14
  }
}
