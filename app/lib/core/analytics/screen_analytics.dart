import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../firebase_app.dart';
import '../settings/app_settings.dart';

final screenAnalyticsProvider = Provider<ScreenAnalytics>(
  (ref) => ScreenAnalytics(ref.watch(firebaseAppProvider), ref.watch(appSettingsProvider)),
);

/// 본 화면의 이름을 GA4에 남긴다. 이름은 `/clubs/:id` 같은 주소의 틀이고, 번호와 검색어는 보내지 않는다.
class ScreenAnalytics {
  ScreenAnalytics(this._firebase, this._settings) {
    // 앱을 다시 설치하면 iOS에는 우리 설정만 남고 Firebase의 것은 켜진 채라 다시 맞춘다
    if (!_settings.usageStats) _setCollection(false);
  }

  final Future<void> _firebase;
  final AppSettings _settings;

  /// 서비스를 연 주소마다 지금 보고 있는 탭. 탭을 옮겨도 주소가 바뀌지 않아 따로 기억한다.
  final _serviceTabs = <String, String>{};

  /// 마지막으로 남긴 화면. 다른 글로 옮긴 것을 알아보려고 실제 주소도 함께 갖는다. 기기 밖으로 보내지 않는다.
  (String, String)? _last;

  /// 화면을 옮길 때마다 부른다. [route]는 주소의 틀, [path]는 실제 주소다. 같은 화면이 이어지면 남기지 않는다.
  void showRoute(String route, String path) => _log(_serviceTabs[route] ?? route, path);

  /// 주소 [entry]로 연 서비스에서 [tab]으로 옮겼을 때 부른다.
  void showServiceTab(String entry, String tab) {
    _serviceTabs[entry] = tab;
    _log(tab, entry);
  }

  void leaveService(String entry) => _serviceTabs.remove(entry);

  /// 이용 통계를 보낼지 바꾼다. 끄면 머문 시간처럼 Firebase가 스스로 남기는 것도 멈춘다.
  Future<void> setEnabled(bool enabled) async {
    await _settings.setUsageStats(enabled);
    await _setCollection(enabled);
  }

  Future<void> _setCollection(bool enabled) =>
      _try(() => FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(enabled));

  Future<void> _log(String name, String path) async {
    // 개발하면서 연 화면은 통계에 넣지 않는다
    if (!kReleaseMode || !_settings.usageStats || (name, path) == _last) return;
    _last = (name, path);
    await _try(() => FirebaseAnalytics.instance.logScreenView(screenName: name));
  }

  Future<void> _try(Future<void> Function() action) async {
    try {
      await _firebase;
      await action();
    } catch (error) {
      debugPrint('이용 통계를 다루지 못함: ${error.runtimeType}');
    }
  }
}
