import AVFoundation
import Flutter
import Photos
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  /// 화면을 밝게 하기 전의 밝기. 휴대폰 전체의 밝기가 바뀌므로 직접 되돌려야 한다.
  private var brightnessBefore: CGFloat?
  private var isBright = false, isAwake = false

  /// 미니게임의 짧은 소리. 이름은 앱 자산의 주소다.
  private var sounds: [String: AVAudioPlayer] = [:]

  /// 소리를 내는 동안 화면의 움직임이 멈칫하지 않게 따로 낸다.
  private let soundQueue = DispatchQueue(label: "sejongcampus/sound", qos: .userInteractive)

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Flutter가 저장된 로그인을 읽기 전에 해야 한다
    clearKeychainOnNewInstall(application)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  /// 키체인은 앱을 지워도 남는다. 새로 설치하고 처음 켤 때 앞서 쓰던 로그인과 설정을 비운다.
  /// 업데이트한 학생의 로그인은 지우면 안 되므로, 한 번이라도 켠 흔적이 있거나 확인할 수 없으면 그대로 둔다.
  private func clearKeychainOnNewInstall(_ application: UIApplication) {
    let defaults = UserDefaults.standard
    let openedKey = "opened"
    // 잠긴 동안 푸시로 켜지면 기록을 읽지 못할 수 있어 다음에 켤 때 본다
    guard application.isProtectedDataAvailable, !defaults.bool(forKey: openedKey) else { return }
    // 이 표시가 없던 버전도 켜면 알림 패키지가 UserDefaults에, iOS가 이 폴더에 기록을 남긴다
    let hasDefaults = !(defaults.persistentDomain(forName: Bundle.main.bundleIdentifier!) ?? [:]).isEmpty
    let savedState = URL.libraryDirectory.appending(path: "Saved Application State")
    if !hasDefaults && !FileManager.default.fileExists(atPath: savedState.path) {
      // flutter_secure_storage가 쓰는 기본 이름
      SecItemDelete([
        kSecClass: kSecClassGenericPassword,
        kSecAttrService: "flutter_secure_storage_service",
      ] as CFDictionary)
    }
    defaults.set(true, forKey: openedKey)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    KakaoMapFactory.register(with: engineBridge.applicationRegistrar)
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
      UNUserNotificationCenter.current().setBadgeCount(count)
      result(nil)
    }
    FlutterMethodChannel(
      name: "sejongcampus/device",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    ).setMethodCallHandler { [weak self] call, result in
      switch call.method {
      case "setBright":
        self?.setBright(call.arguments as! Bool)
        result(nil)
      case "setAwake":
        self?.isAwake = call.arguments as! Bool
        self?.keepScreenOn()
        result(nil)
      case "loadSounds":
        do {
          try self?.loadSounds(call.arguments as! [String])
          result(nil)
        } catch {
          result(FlutterError(code: "LOAD_SOUNDS_FAILED", message: error.localizedDescription, details: nil))
        }
      case "playSound":
        let sound = self?.sounds[call.arguments as! String]
        self?.soundQueue.async {
          sound?.currentTime = 0
          sound?.play()
        }
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    FlutterMethodChannel(
      name: "sejongcampus/share",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    ).setMethodCallHandler { call, result in
      guard call.method == "text", let text = call.arguments as? String else {
        return result(FlutterMethodNotImplemented)
      }
      let window = UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.keyWindow }.first
      window?.rootViewController?.present(
        UIActivityViewController(activityItems: [text], applicationActivities: nil), animated: true)
      result(nil)
    }
    FlutterMethodChannel(
      name: "sejongcampus/document",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    ).setMethodCallHandler { call, result in
      guard let arguments = call.arguments as? [String: Any],
        let name = arguments["name"] as? String,
        let pdf = (arguments["pdf"] as? FlutterStandardTypedData)?.data
      else { return result(FlutterMethodNotImplemented) }
      switch call.method {
      case "print": printPdf(name, pdf, result)
      case "share": sharePdf(name, pdf, result)
      default: result(FlutterMethodNotImplemented)
      }
    }
    FlutterMethodChannel(
      name: "sejongcampus/photo",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    ).setMethodCallHandler { call, result in
      guard let png = call.arguments as? FlutterStandardTypedData else {
        return result(FlutterMethodNotImplemented)
      }
      if call.method == "save" { return savePhoto(png.data, result) }
      guard call.method == "toJpeg" else { return result(FlutterMethodNotImplemented) }
      DispatchQueue.global(qos: .userInitiated).async {
        let jpeg = UIImage(data: png.data)?.jpegData(compressionQuality: 0.85)
        DispatchQueue.main.async {
          result(jpeg.map(FlutterStandardTypedData.init(bytes:))
            ?? FlutterError(code: "TO_JPEG_FAILED", message: nil, details: nil))
        }
      }
    }
  }

  private func keepScreenOn() {
    UIApplication.shared.isIdleTimerDisabled = isBright || isAwake
  }

  private func setBright(_ isOn: Bool) {
    isBright = isOn
    keepScreenOn()
    let screen = UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.screen }.first
    if isOn {
      brightnessBefore = screen?.brightness
      screen?.brightness = 1
    } else if let brightness = brightnessBefore {
      screen?.brightness = brightness
      brightnessBefore = nil
    }
  }

  private func loadSounds(_ assets: [String]) throws {
    // 무음 스위치를 따르고 듣던 음악과 함께 난다
    try AVAudioSession.sharedInstance().setCategory(.ambient)
    for asset in assets where sounds[asset] == nil {
      let path = Bundle.main.path(forResource: FlutterDartProject.lookupKey(forAsset: asset), ofType: nil)
      let sound = try AVAudioPlayer(contentsOf: URL(fileURLWithPath: path ?? asset))
      sound.prepareToPlay()
      sounds[asset] = sound
    }
  }
}

private func printPdf(_ name: String, _ pdf: Data, _ result: FlutterResult) {
  let info = UIPrintInfo.printInfo()
  info.jobName = name
  let printer = UIPrintInteractionController.shared
  printer.printInfo = info
  printer.printingItem = pdf
  let isOpened = printer.present(animated: true)
  result(isOpened ? nil : FlutterError(code: "PRINT_FAILED", message: nil, details: nil))
}

/// 파일로 넘겨야 이름이 남고 "파일에 저장"이 나온다. 공유 창이 닫히면 지운다.
private func sharePdf(_ name: String, _ pdf: Data, _ result: FlutterResult) {
  let file = FileManager.default.temporaryDirectory.appendingPathComponent(name)
  do {
    try pdf.write(to: file, options: .completeFileProtection)
  } catch {
    return result(FlutterError(code: "SHARE_FAILED", message: error.localizedDescription, details: nil))
  }
  let sheet = UIActivityViewController(activityItems: [file], applicationActivities: nil)
  sheet.completionWithItemsHandler = { _, _, _, _ in try? FileManager.default.removeItem(at: file) }
  let window = UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.keyWindow }.first
  window?.rootViewController?.present(sheet, animated: true)
  result(nil)
}

/// 사진첩에 넣기만 하는 권한을 묻고 넣는다. 사진첩의 사진은 읽지 않는다.
private func savePhoto(_ png: Data, _ result: @escaping FlutterResult) {
  let finish = { (code: String?) in
    DispatchQueue.main.async { result(code.map { FlutterError(code: $0, message: nil, details: nil) }) }
  }
  PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
    guard status == .authorized || status == .limited else { return finish("DENIED") }
    PHPhotoLibrary.shared().performChanges {
      PHAssetCreationRequest.forAsset().addResource(with: .photo, data: png, options: nil)
    } completionHandler: { isSaved, _ in finish(isSaved ? nil : "SAVE_FAILED") }
  }
}
