import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

const _storage = FlutterSecureStorage();
const _maxRecent = 16;

String _key(String memberId) => 'recent_emoticons_$memberId';

/// 최근에 보낸 이모티콘의 id. 이 기기에만 두고, 한 기기를 함께 써도 섞이지 않게 회원마다 나눈다.
Future<List<String>> readRecentEmoticons(String memberId) async {
  try {
    return [...?(await _storage.read(key: _key(memberId)))?.split(',').where((id) => id.isNotEmpty)];
  } catch (error) {
    debugPrint('최근 이모티콘을 읽지 못함: ${error.runtimeType}');
    return const [];
  }
}

Future<void> addRecentEmoticon(String memberId, String id) async {
  final recent = await readRecentEmoticons(memberId);
  try {
    await _storage.write(
      key: _key(memberId),
      value: [id, ...recent.where((it) => it != id)].take(_maxRecent).join(','),
    );
  } catch (error) {
    // 최근 목록이 없어도 보내는 데 지장이 없다
    debugPrint('최근 이모티콘을 저장하지 못함: ${error.runtimeType}');
  }
}
