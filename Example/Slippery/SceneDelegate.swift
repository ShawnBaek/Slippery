import UIKit

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
  var window: UIWindow?

  func scene(
    _ scene: UIScene, willConnectTo session: UISceneSession,
    options connectionOptions: UIScene.ConnectionOptions
  ) {
    guard let scene = scene as? UIWindowScene else { return }
    let stays = StaysViewController()
    stays.tabBarItem = UITabBarItem(
      title: "Stays", image: UIImage(systemName: "house"),
      selectedImage: UIImage(systemName: "house.fill"))
    let tabs = UITabBarController()
    tabs.viewControllers = [
      stays, PickerViewController(mode: .dates), PickerViewController(mode: .numbers),
    ]
    let window = UIWindow(windowScene: scene)
    window.tintColor = .label
    window.rootViewController = tabs
    self.window = window
    window.makeKeyAndVisible()
    #if DEBUG || SLIPPERY_PROFILING
      switch ProcessInfo.processInfo.environment["SLIPPERY_PREVIEW"] {
      case "play": stays.preview(standard: false, autoplay: true)
      case "standard": stays.preview(standard: true, autoplay: false)
      case "play-standard": stays.preview(standard: true, autoplay: true)
      case "dates": tabs.selectedIndex = 1
      case "numbers": tabs.selectedIndex = 2
      default: break
      }
    #endif
  }
}
