import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// 카카오맵 SDK가 주는 오픈소스 고지문. 플랫폼마다 내용이 다르고, 라이선스 화면을 열 때만 읽는다.
Stream<LicenseEntry> kakaoMapsLicense() async* {
  final (name, file) = defaultTargetPlatform == TargetPlatform.iOS
      ? ('KakaoMapsSDK', 'kakao_maps_ios')
      : ('KakaoMaps SDK Android', 'kakao_maps_android');
  yield LicenseEntryWithLineBreaks([name], await rootBundle.loadString('assets/licenses/$file.txt', cache: false));
}
