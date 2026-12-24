import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    FlutterMethodChannel(
      name: "sejongcampus/app_icon",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    ).setMethodCallHandler { call, result in
      guard call.method == "set", let avatar = call.arguments as? String else {
        return result(FlutterMethodNotImplemented)
      }
      // GATE는 기본 아이콘이라 대체 이름이 없다
      let name = avatar == "GATE" ? nil : "AppIcon-\(avatar)"
      let app = UIApplication.shared
      guard app.supportsAlternateIcons, app.alternateIconName != name else { return result(nil) }
      app.setAlternateIconName(name) { error in
        result(error.map {
          FlutterError(code: "SET_ICON_FAILED", message: $0.localizedDescription, details: nil)
        })
      }
    }
    FlutterMethodChannel(
      name: "sejongcampus/notifications",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    ).setMethodCallHandler { call, result in
      guard call.method == "setBadge", let count = call.arguments as? Int else {
        return result(FlutterMethodNotImplemented)
      }
      if #available(iOS 16.0, *) {
        UNUserNotificationCenter.current().setBadgeCount(count)
      } else {
        UIApplication.shared.applicationIconBadgeNumber = count
      }
      result(nil)
    }
  }
}
