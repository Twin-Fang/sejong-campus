import Flutter
import KakaoMapsSDK
import UIKit

private let name = "sejongcampus/kakao_map"

/// 가게 화면의 카카오맵을 Flutter에 잇는다.
final class KakaoMapFactory: NSObject, FlutterPlatformViewFactory {
  private let messenger: FlutterBinaryMessenger

  static func register(with registrar: FlutterBaseRegistrar) {
    let messenger = registrar.messenger()
    FlutterMethodChannel(name: name, binaryMessenger: messenger).setMethodCallHandler { call, result in
      guard call.method == "isAvailable" else { return result(FlutterMethodNotImplemented) }
      result(prepare())
    }
    registrar.register(KakaoMapFactory(messenger: messenger), withId: name)
  }

  /// 키는 빌드할 때 app/.env에서 옮겨 담는다(Copy Kakao Map Key). 없으면 거짓이다.
  private static func prepare() -> Bool {
    if !SDKInitializer.GetAppKey().isEmpty { return true }
    guard let file = Bundle.main.url(forResource: "KakaoNativeAppKey", withExtension: "txt"),
      let key = try? String(contentsOf: file, encoding: .utf8).trimmingCharacters(in: .whitespacesAndNewlines),
      !key.isEmpty
    else { return false }
    SDKInitializer.InitSDK(appKey: key)
    return true
  }

  private init(messenger: FlutterBinaryMessenger) {
    self.messenger = messenger
  }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?) -> FlutterPlatformView {
    KakaoMapView(
      frame: frame, channel: FlutterMethodChannel(name: "\(name)/\(viewId)", binaryMessenger: messenger),
      args: args as! [String: Any])
  }
}

/// 크기가 정해진 뒤에 지도를 켜려고 자리를 잡은 때를 알려 준다.
private final class MapContainer: KMViewContainer {
  var onLayout: (() -> Void)?

  override func layoutSubviews() {
    super.layoutSubviews()
    if !bounds.isEmpty { onLayout?() }
  }
}

/// 핀 하나가 있는 지도. 핀의 그림과 위치는 이 화면의 메모리에만 있다.
private final class KakaoMapView: NSObject, FlutterPlatformView, MapControllerDelegate {
  private static let viewName = "map"

  private let container: MapContainer
  private let controller: KMController
  private let channel: FlutterMethodChannel
  private let at: MapPoint
  private let level: Int
  private let pin: UIImage?
  private var map: KakaoMap? { controller.getView(Self.viewName) as? KakaoMap }

  init(frame: CGRect, channel: FlutterMethodChannel, args: [String: Any]) {
    container = MapContainer(frame: frame)
    controller = KMController(viewContainer: container)
    self.channel = channel
    at = MapPoint(longitude: args["longitude"] as! Double, latitude: args["latitude"] as! Double)
    level = args["level"] as! Int
    pin = UIImage(data: (args["pin"] as! FlutterStandardTypedData).data)
    super.init()
    controller.delegate = self
    container.onLayout = { [weak self] in self?.start() }
    channel.setMethodCallHandler { [weak self] call, result in
      switch call.method {
      case "zoomIn": self?.zoom(by: 1)
      case "zoomOut": self?.zoom(by: -1)
      default: return result(FlutterMethodNotImplemented)
      }
      result(nil)
    }
    let center = NotificationCenter.default
    center.addObserver(self, selector: #selector(pause), name: UIApplication.willResignActiveNotification, object: nil)
    center.addObserver(self, selector: #selector(resume), name: UIApplication.didBecomeActiveNotification, object: nil)
  }

  deinit {
    controller.pauseEngine()
    controller.resetEngine()
  }

  func view() -> UIView { container }

  private func start() {
    if controller.isEnginePrepared {
      map?.viewRect = container.bounds
    } else {
      controller.prepareEngine()
      resume()
    }
  }

  @objc private func resume() {
    // 앱이 앞에 있을 때만 그릴 수 있다
    if controller.isEnginePrepared && UIApplication.shared.applicationState == .active { controller.activateEngine() }
  }

  @objc private func pause() {
    controller.pauseEngine()
  }

  private func zoom(by step: Int) {
    guard let map else { return }
    map.animateCamera(
      cameraUpdate: CameraUpdate.make(zoomLevel: map.zoomLevel + step, mapView: map),
      options: CameraAnimationOptions(autoElevation: false, consecutive: true, durationInMillis: 200))
  }

  func addViews() {
    controller.addView(MapviewInfo(viewName: Self.viewName, viewInfoName: "map", defaultPosition: at, defaultLevel: level))
  }

  func addViewSucceeded(_ viewName: String, viewInfoName: String) {
    guard let map else { return }
    map.viewRect = container.bounds
    let labels = map.getLabelManager()
    // 그림의 아래 끝이 가게의 자리다
    let icon = PoiIconStyle(symbol: pin, anchorPoint: CGPoint(x: 0.5, y: 1))
    labels.addPoiStyle(PoiStyle(styleID: "pin", styles: [PerLevelPoiStyle(iconStyle: icon)]))
    let layer = labels.addLabelLayer(
      option: LabelLayerOptions(
        layerID: "pin", competitionType: .none, competitionUnit: .symbolFirst, orderType: .rank, zOrder: 10_001))
    layer?.addPoi(option: PoiOptions(styleID: "pin"), at: at)?.show()
  }

  func addViewFailed(_ viewName: String, viewInfoName: String) {
    channel.invokeMethod("failed", arguments: nil)
  }

  func authenticationFailed(_ errorCode: Int, desc: String) {
    channel.invokeMethod("failed", arguments: nil)
  }
}
