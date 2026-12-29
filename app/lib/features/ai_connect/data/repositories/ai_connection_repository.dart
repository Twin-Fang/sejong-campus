import 'package:dio/dio.dart';

import '../../../notice/data/repositories/guard_request.dart';
import '../../domain/entities/ai_connection.dart';

/// 서버의 `/api/mcp/connections`. 연결을 허용하는 것은 웹에서만 한다.
class AiConnectionRepository {
  const AiConnectionRepository(this._dio);

  static const _root = '/api/mcp/connections';

  final Dio _dio;

  Future<List<AiConnection>> getConnections() => guardRequest(() async {
    final rows = (await _dio.get<List<dynamic>>(_root)).data!.cast<Map<String, dynamic>>();
    return [for (final row in rows) _fromJson(row)];
  });

  Future<void> disconnect(String id) => guardRequest(() => _dio.delete<void>('$_root/${Uri.encodeComponent(id)}'));

  AiConnection _fromJson(Map<String, dynamic> json) => (
    id: json['id'] as String,
    name: json['clientName'] as String,
    host: json['host'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String),
    lastUsedAt: switch (json['lastUsedAt']) {
      final String at => DateTime.parse(at),
      _ => null,
    },
  );
}
