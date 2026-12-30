import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

const _channel = MethodChannel('sejongcampus/notifications');

/// 안드로이드의 알림 채널을 도메인마다 만든다. 휴대폰 설정에서도 도메인별로 소리를 바꾸거나 끌 수 있다.
/// 이미 있는 채널은 이름만 바뀐다.
Future<void> setPushChannels(Map<String, String> labels) async {
  if (defaultTargetPlatform == TargetPlatform.android) await _channel.invokeMethod<void>('setChannels', labels);
}

/// iPhone의 앱 아이콘에 읽지 않은 수를 보인다. 0이면 지운다.
Future<void> setAppBadge(int count) async {
  if (defaultTargetPlatform == TargetPlatform.iOS) await _channel.invokeMethod<void>('setBadge', count);
}

/// 안드로이드의 잠금화면과 알림 창에 흐르는 공부 시간을 보인다. 이미 있으면 바꾼다.
/// [startedAt]은 기기 시각이고, [timeout]이 지나면 앱이 꺼져 있어도 사라진다.
Future<void> showStudyTime({required DateTime startedAt, required Duration timeout}) async {
  if (defaultTargetPlatform != TargetPlatform.android) return;
  await _channel.invokeMethod<void>('showStudyTime', {
    'startedAt': startedAt.millisecondsSinceEpoch,
    'timeout': timeout.inMilliseconds,
  });
}

Future<void> hideStudyTime() async {
  if (defaultTargetPlatform == TargetPlatform.android) await _channel.invokeMethod<void>('hideStudyTime');
}
