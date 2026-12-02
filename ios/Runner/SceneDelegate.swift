import Flutter
import UIKit
import app_links

class SceneDelegate: FlutterSceneDelegate {
  override func scene(
    _ scene: UIScene,
    willConnectTo session: UISceneSession,
    options connectionOptions: UIScene.ConnectionOptions
  ) {
    deliver(connectionOptions.urlContexts.map(\.url))
    deliver(connectionOptions.userActivities.compactMap(\.webpageURL))
    super.scene(scene, willConnectTo: session, options: connectionOptions)
    keepLaunchArtwork(in: scene)
  }

  override func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
    deliver(URLContexts.map(\.url))
    super.scene(scene, openURLContexts: URLContexts)
  }

  override func scene(_ scene: UIScene, continue userActivity: NSUserActivity) {
    if let url = userActivity.webpageURL {
      deliver([url])
    }
    super.scene(scene, continue: userActivity)
  }

  /// The plugin can miss a link when the scene arrives before registration.
  private func deliver(_ urls: [URL]) {
    for url in urls {
      AppLinks.shared.handleLink(url: url)
    }
  }

  /// Keeps the window white until Flutter draws.
  ///
  /// UIKit already shows the launch storyboard until the first frame.
  /// Loading that storyboard again leaves it on top of the animation.
  private func keepLaunchArtwork(in scene: UIScene) {
    let sky = UIColor.white
    guard let windowScene = scene as? UIWindowScene else { return }
    var windows = windowScene.windows
    if windows.isEmpty, let window {
      windows = [window]
    }
    for item in windows {
      item.backgroundColor = sky
      guard let controller = flutterController(from: item.rootViewController) else {
        continue
      }
      controller.view.backgroundColor = sky
    }
  }

  private func flutterController(from controller: UIViewController?) -> FlutterViewController? {
    if let flutter = controller as? FlutterViewController {
      return flutter
    }
    for child in controller?.children ?? [] {
      if let flutter = flutterController(from: child) {
        return flutter
      }
    }
    return nil
  }
}
