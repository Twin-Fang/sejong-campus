import 'package:flutter/widgets.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../auth/domain/entities/me.dart';
import '../../domain/game_rules.dart';

const _storage = FlutterSecureStorage();

String _key(String memberId) => 'game_nickname_$memberId';

/// 방에서 쓸 이름의 처음 값. 전에 쓴 이름이 없으면 성을 뺀 이름이다. 이 기기에만 두고 회원마다 나눈다. 퀴즈도 쓰고, 쓸 수 있는 길이([maxLength])만 다르다.
Future<String> firstNickname(Me me, {int maxLength = nameLength}) async {
  String? kept;
  try {
    kept = await _storage.read(key: _key(me.id));
  } catch (error) {
    debugPrint('방에서 쓰던 이름을 읽지 못함: ${error.runtimeType}');
  }
  final name = me.name.characters;
  return (kept?.characters ?? (name.length > 1 ? name.skip(1) : name)).take(maxLength).toString();
}

Future<void> keepNickname(Me me, String nickname) async {
  try {
    await _storage.write(key: _key(me.id), value: nickname);
  } catch (error) {
    // 다음에 다시 적으면 된다
    debugPrint('방에서 쓴 이름을 저장하지 못함: ${error.runtimeType}');
  }
}
