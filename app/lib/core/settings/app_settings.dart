import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../theme/app_haptics.dart';

const _themeKey = 'theme_mode';
const _hapticsKey = 'haptics';
const _introKey = 'intro_seen';
const _avatarKey = 'avatar';

/// main에서 저장된 값을 읽어 넣는다.
final appSettingsProvider = Provider<AppSettings>((ref) => throw UnimplementedError('main에서 덮어쓴다'));

/// 이 기기에서 앱을 쓰는 방법. 로그인과 상관없이 기기에 남는다. 바뀌면 알린다.
class AppSettings extends ChangeNotifier {
  AppSettings._(this._themeMode, this._introSeen, [this._avatar]);

  static const _storage = FlutterSecureStorage();

  ThemeMode _themeMode;
  bool _introSeen;
  String? _avatar;

  ThemeMode get themeMode => _themeMode;
  bool get haptics => AppHaptics.enabled;

  /// 첫 소개를 봤는지. 한 번 보면 다시 나오지 않는다.
  bool get introSeen => _introSeen;

  /// 마지막으로 본 내 캐릭터 값. 시작 화면은 서버의 답을 기다릴 수 없어 이것을 쓴다.
  String? get avatar => _avatar;

  static Future<AppSettings> load() async {
    try {
      final [theme, haptics, intro, avatar] = await Future.wait([
        for (final key in const [_themeKey, _hapticsKey, _introKey, _avatarKey]) _storage.read(key: key),
      ]);
      AppHaptics.enabled = haptics != 'false';
      return AppSettings._(ThemeMode.values.asNameMap()[theme] ?? ThemeMode.system, intro == 'true', avatar);
    } catch (error) {
      debugPrint('앱 설정을 읽지 못함: ${error.runtimeType}');
      return AppSettings._(ThemeMode.system, false);
    }
  }

  Future<void> setThemeMode(ThemeMode mode) {
    _themeMode = mode;
    return _save(_themeKey, mode.name);
  }

  Future<void> setHaptics(bool enabled) {
    AppHaptics.enabled = enabled;
    return _save(_hapticsKey, '$enabled');
  }

  Future<void> finishIntro() {
    _introSeen = true;
    return _save(_introKey, 'true');
  }

  Future<void> setAvatar(String code) async {
    if (_avatar == code) return;
    _avatar = code;
    await _save(_avatarKey, code);
  }

  // 저장하지 못해도 앱을 켜 둔 동안에는 바꾼 대로 쓴다
  Future<void> _save(String key, String value) async {
    notifyListeners();
    try {
      await _storage.write(key: key, value: value);
    } catch (error) {
      debugPrint('앱 설정을 저장하지 못함: ${error.runtimeType}');
    }
  }
}
