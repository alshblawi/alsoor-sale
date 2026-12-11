import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let listingImagePicker = ListingImagePicker()

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    StartupTrace.mark("didFinishLaunching_begin")
    let launched = super.application(
      application,
      didFinishLaunchingWithOptions: launchOptions
    )
    StartupTrace.mark("didFinishLaunching_afterSuper")
    UNUserNotificationCenter.current().delegate = self
    // Defer APNs registration so it does not compete with the first splash frame.
    DispatchQueue.main.async {
      application.registerForRemoteNotifications()
      StartupTrace.mark("registerForRemoteNotifications")
    }
    return launched
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    StartupTrace.mark("implicitEngine_initialized")
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    listingImagePicker.register(
      messenger: engineBridge.applicationRegistrar.messenger()
    )
    AppAttestChannel.register(
      messenger: engineBridge.applicationRegistrar.messenger()
    )
    StartupTrace.mark("plugins_registered")
  }
}
