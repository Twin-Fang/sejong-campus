import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// 내 지식을 마지막으로 본 시각. 웹처럼 기기에 하나만 둔다.
class KnowledgeVisitDataSource {
  const KnowledgeVisitDataSource();

  static const _key = 'cg_know_seen';
  static const _storage = FlutterSecureStorage();

  /// 지난 방문 시각을 돌려주고 [now]를 남긴다. 저장소를 못 써도 그래프는 보여야 해서 오류는 넘긴다.
  Future<DateTime?> visit(DateTime now) async {
    try {
      final last = await _storage.read(key: _key);
      await _storage.write(key: _key, value: now.toUtc().toIso8601String());
      return last == null ? null : DateTime.tryParse(last);
    } catch (error) {
      debugPrint('방문 시각을 읽거나 남기지 못함: ${error.runtimeType}');
      return null;
    }
  }
}
