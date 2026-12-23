/// 화면에 보여 줄 수 있는 오류. [message]는 그대로 보이는 해요체 문구다.
class AppException implements Exception {
  const AppException({required this.message, required this.reason, this.statusCode});

  final String message;

  /// 서버의 오류 코드. 서버에 닿지 못했으면 NO_SERVER다.
  final String reason;
  final int? statusCode;

  @override
  String toString() => 'AppException($statusCode $reason): $message';
}

const _unexpectedMessage = '문제가 생겨서 보여 주지 못했어요. 잠시 뒤 다시 시도해 주세요.';

String errorMessageOf(Object error) => error is AppException ? error.message : _unexpectedMessage;
