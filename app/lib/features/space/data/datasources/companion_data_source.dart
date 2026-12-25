import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// 전에 함께 쓴 사람을 이 기기의 암호화된 저장소에 둔다. 저장소를 못 써도 예약은 되어야 해서 오류는 넘긴다.
class CompanionDataSource {
  const CompanionDataSource();

  // 다른 학생의 정보라 다른 기기로 옮겨지거나 백업에 담기지 않게 한다
  static const _storage = FlutterSecureStorage(
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock_this_device),
  );

  String _key(String memberId) => 'space_companions_$memberId';

  Future<String?> read(String memberId) async {
    try {
      return await _storage.read(key: _key(memberId));
    } catch (error) {
      debugPrint('함께 쓴 사람을 읽지 못함: ${error.runtimeType}');
      return null;
    }
  }

  Future<void> write(String memberId, String companions) async {
    try {
      await _storage.write(key: _key(memberId), value: companions);
    } catch (error) {
      debugPrint('함께 쓴 사람을 저장하지 못함: ${error.runtimeType}');
    }
  }
}
