import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// 로그인 쿠키(cg_session)의 값 하나를 기기의 암호화된 저장소에 보관한다. 바뀌면 알린다.
class SessionStore extends ChangeNotifier {
  SessionStore._(this._token);

  static const cookieName = 'cg_session';

  // 다른 기기로 옮겨지거나 백업에 담기지 않게 이 기기에만 둔다
  static const _storage = FlutterSecureStorage(
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock_this_device),
  );

  String? _token;

  String? get token => _token;
  bool get isLoggedIn => _token != null;

  static Future<SessionStore> load() async {
    try {
      return SessionStore._(await _storage.read(key: cookieName));
    } catch (error) {
      // 읽지 못해도 앱은 켜져야 한다. 다시 로그인하면 새 값으로 덮인다
      debugPrint('로그인 정보를 읽지 못함: ${error.runtimeType}');
      return SessionStore._(null);
    }
  }

  /// [token]이 null이면 지운다(로그아웃).
  Future<void> save(String? token) async {
    if (token == _token) return;
    _token = token;
    try {
      if (token == null) {
        await _storage.delete(key: cookieName);
      } else {
        await _storage.write(key: cookieName, value: token);
      }
    } finally {
      notifyListeners();
    }
  }
}
