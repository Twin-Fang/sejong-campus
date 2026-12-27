import 'dart:math';

import '../../../../core/errors/app_exception.dart';

const _recheckFrom = Duration(minutes: 30);
const _recheckTo = Duration(minutes: 2);

const _tries = 6;
// 서버가 두 대면 시계가 조금 다를 수 있다
const _earlySeconds = .3;

// 화면을 다시 받으면 서버가 조건을 확인해 두는 거절
const _checkFirst = {'ENTRY_CHECK_REQUIRED', 'PROMOTION_CHECK_REQUIRED'};

final _random = Random();

/// 모두 같은 순간에 묻지 않게 [whole] 안에서 아무 때나 고른다.
Duration randomPart(Duration whole) => whole * _random.nextDouble();

/// 서버는 신청할 수 있는지 확인한 것을 한 시간만 기억한다. 일찍 열어 둔 화면은 여는 순간에 몰리지 않게 그 전에 흩어져
/// 한 번 더 확인한다. 그때까지 남은 시간이고, 곧 열려서 확인하지 않아도 되면 null이다.
Duration? recheckDelay(DateTime opensAt, DateTime now) {
  final left = opensAt.difference(now) - _recheckFrom;
  return left > Duration.zero ? left + randomPart(_recheckFrom - _recheckTo) : null;
}

/// 신청하거나 받는다. 몰려서 거절되거나 접속이 끊기면 조금씩 어긋나게 몇 번 다시 보낸다. 같은 학생이 여러 번 보내도 서버가
/// 같은 순번을 준다. [isAlive]가 false면 그만둔다.
Future<T> sendWithRetry<T>(
  Future<T> Function() send, {
  required Future<void> Function() recheck,
  required bool Function() isAlive,
}) async {
  var check = false;
  for (var tries = 1; ; tries++) {
    try {
      if (check) await recheck();
      check = false;
      return await send();
    } on AppException catch (error) {
      final delay = _retryDelay(error);
      if (delay == null || tries == _tries || !isAlive()) rethrow;
      check |= _checkFirst.contains(error.reason);
      if (delay > 0) {
        await Future<void>.delayed(
          Duration(milliseconds: ((delay + _random.nextDouble() * delay * tries) * 1000).round()),
        );
      }
    }
  }
}

/// 몇 초 뒤에 다시 보낼지. 다시 보내도 달라지지 않는 거절이면 null이다.
double? _retryDelay(AppException error) {
  if (_checkFirst.contains(error.reason)) return 0;
  if (error.reason == 'ENTRY_NOT_OPEN' || error.reason == 'PROMOTION_NOT_OPEN') return _earlySeconds;
  final status = error.statusCode;
  // 접속이 끊겼거나 앞단(프록시)이 낸 오류에는 Retry-After가 없다. 그때는 서버가 쓰는 값만큼 기다린다
  if (status != null && status != 429 && status < 500) return null;
  return (error.retryAfter ?? (error.reason == 'ENTRY_TOO_FAST' ? 10 : 1)).toDouble();
}
