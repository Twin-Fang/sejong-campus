import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _installedKey = 'installed';

/// 새로 깐 앱이면 로그인과 앱 설정을 지운다. iOS의 키체인은 앱을 지워도 남지만
/// shared_preferences는 함께 지워지므로, 표시가 없으면 새로 깐 것이다. 저장된 값을 읽기 전에 부른다.
Future<void> clearOnFreshInstall() async {
  try {
    final preferences = SharedPreferencesAsync();
    if (await preferences.getBool(_installedKey) ?? false) return;
    await const FlutterSecureStorage().deleteAll();
    await preferences.setBool(_installedKey, true);
  } catch (error) {
    // 지우지 못해도 앱은 켜져야 한다. 표시를 남기지 않아 다음에 다시 지운다
    debugPrint('새로 설치한 앱의 저장 값을 지우지 못함: ${error.runtimeType}');
  }
}
