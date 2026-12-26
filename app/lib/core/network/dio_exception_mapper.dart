import 'package:dio/dio.dart';

import '../errors/app_exception.dart';

const _offlineMessage = '지금은 서버에 연결하지 못했어요. 잠시 뒤 다시 시도해 주세요.';

/// 서버 오류는 {reason, message} 꼴이다. 앞단(프록시)이 낸 오류는 JSON이 아닐 수 있다.
AppException toAppException(DioException error) {
  final body = error.response?.data;
  final fields = body is Map<String, dynamic> ? body : const <String, dynamic>{};
  final reason = fields['reason'];
  final message = fields['message'];
  return AppException(
    statusCode: error.response?.statusCode,
    reason: reason is String ? reason : 'NO_SERVER',
    message: message is String ? message : _offlineMessage,
    retryAfter: int.tryParse(error.response?.headers.value('retry-after') ?? ''),
  );
}
