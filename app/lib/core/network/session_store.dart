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
  bool _expired = false;

  String? get token => _token;
  bool get isLoggedIn => _token != null;

  /// 쓰는 중에 로그인이 풀렸는지. 로그인 화면은 한 번만 열면 되므로 읽으면 지운다.
  bool takeExpired() {
    final expired = _expired;
    _expired = false;
    return expired;
  }

  /// 서버가 로그인이 풀렸다고 했다.
  Future<void> expire() async {
    _expired = true;
    await save(null);
  }

  static Future<SessionStore> load() async {
    try {
      return SessionStore._(await _storage.read(key: cookieName));
    } catch (error) {
      // 읽지 못해도 앱은 켜져야 한다. 다시 로그인하면 새 값으로 덮인다
      debugPrint('로그인 정보를 읽지 못함: ${error.runtimeType}');
      return SessionStore._(null);
    }
  }

  /// [token]이 null이면 지운다(로그아웃). 저장소에 쓰거나 지우지 못하면 false다.
  Future<bool> save(String? token) async {
    // 지우기는 앞서 실패했을 수 있어 이미 null이어도 다시 한다
    if (token != null && token == _token) return true;
    final changed = token != _token;
    if (token != null) _expired = false;
    _token = token;
    try {
      await (token == null ? _storage.delete(key: cookieName) : _storage.write(key: cookieName, value: token));
      return true;
    } catch (error) {
      debugPrint('로그인 정보를 저장소에 반영하지 못함: ${error.runtimeType}');
      return false;
    } finally {
      if (changed) notifyListeners();
    }
  }
}
