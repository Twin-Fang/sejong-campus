import 'package:flutter/foundation.dart';

enum AdminAccess {
  /// 본인인지 확인하기 전이다.
  locked,
  open,

  /// 관리자 명단에 없다.
  denied,
}

const adminHome = '/admin';

bool isAdminPath(String path) => path == adminHome || path.startsWith('$adminHome/');

/// 관리 화면을 보여도 되는지. 들어올 때마다, 그리고 앱을 나갔다 올 때마다 잠긴다. 권한은 서버가 따로 확인한다.
class AdminLock extends ChangeNotifier {
  bool _isInside = false;
  bool _wasOpened = false;
  AdminAccess _access = AdminAccess.locked;

  /// 지금 보는 화면이 관리 화면이다.
  bool get isInside => _isInside;

  /// 들어온 뒤로 한 번은 확인했다. 그전에는 관리 화면을 만들지 않는다.
  bool get wasOpened => _wasOpened;

  AdminAccess get access => _access;

  set isInside(bool value) {
    if (value == _isInside) return;
    _isInside = value;
    _wasOpened = false;
    _access = AdminAccess.locked;
    notifyListeners();
  }

  void open() {
    _wasOpened = true;
    _change(AdminAccess.open);
  }

  void lock() => _change(AdminAccess.locked);

  // 내 정보에서 건수만 묻다가 거절되면 관리 화면은 열려 있지 않다
  void deny() {
    if (_isInside) _change(AdminAccess.denied);
  }

  void _change(AdminAccess access) {
    if (access == _access) return;
    _access = access;
    notifyListeners();
  }
}
