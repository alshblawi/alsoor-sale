import Flutter
import UIKit
import app_links

class SceneDelegate: FlutterSceneDelegate {
  private static let startupChannelName = "alsoor/startup"
  private weak var flutterViewController: FlutterViewController?
  private var splashDismissed = false

  override func scene(
    _ scene: UIScene,
    willConnectTo session: UISceneSession,
    options connectionOptions: UIScene.ConnectionOptions
  ) {
    StartupTrace.mark("scene_willConnect_begin")
    deliver(connectionOptions.urlContexts.map(\.url))
    deliver(connectionOptions.userActivities.compactMap(\.webpageURL))
    super.scene(scene, willConnectTo: session, options: connectionOptions)
    StartupTrace.mark("scene_willConnect_afterSuper")
    prepareFlutterSurface(in: scene)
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

  /// Keep LaunchScreen → Flutter seamless (pure #FFFFFF).
  ///
  /// Important: do NOT replace `splashScreenView` with a new UIView — that
  /// left a blank white surface that never showed the Dart splash on the
  /// debug simulator. Flutter already attaches the UILaunchStoryboardName
  /// (AlsoorBrand, artwork hidden → plain white). We only whiten it, then
  /// clear it when Dart signals the first painted frame so we do not wait
  /// for the slower native didRender callback (~1.3–1.9s on debug sim).
  private func prepareFlutterSurface(in scene: UIScene, attempt: Int = 0) {
    let sky = UIColor.white
    guard let windowScene = scene as? UIWindowScene else { return }
    var windows = windowScene.windows
    if windows.isEmpty, let window {
      windows = [window]
    }
    var prepared = false
    for item in windows {
      item.backgroundColor = sky
      guard let controller = flutterController(from: item.rootViewController) else {
        continue
      }
      flutterViewController = controller
      controller.view.backgroundColor = sky
      if let splash = controller.splashScreenView {
        splash.backgroundColor = sky
        for sub in splash.subviews {
          sub.isHidden = true
        }
        StartupTrace.mark("splashScreenView_whitened")
      }
      registerStartupChannel(on: controller)
      controller.setFlutterViewDidRenderCallback { [weak self] in
        StartupTrace.mark("flutterView_didRender")
        self?.dismissNativeSplash(reason: "didRender")
      }
      StartupTrace.mark("flutterSurface_prepared")
      prepared = true
    }
    // Scene may connect before Flutter attaches its window — retry briefly.
    if !prepared && attempt < 20 {
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { [weak self] in
        self?.prepareFlutterSurface(in: scene, attempt: attempt + 1)
      }
    }
  }

  private func registerStartupChannel(on controller: FlutterViewController) {
    let channel = FlutterMethodChannel(
      name: Self.startupChannelName,
      binaryMessenger: controller.engine.binaryMessenger
    )
    channel.setMethodCallHandler { [weak self] (call: FlutterMethodCall, result: @escaping FlutterResult) in
      if call.method == "flutterFirstFrame" {
        StartupTrace.mark("dart_firstFrame_signal")
        self?.dismissNativeSplash(reason: "dart")
        result(nil)
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private func dismissNativeSplash(reason: String) {
    guard !splashDismissed else { return }
    splashDismissed = true
    StartupTrace.mark("splashCover_dismissed_\(reason)")
    // Only clear the existing Flutter-managed splash — never assign a replacement.
    flutterViewController?.splashScreenView = nil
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
