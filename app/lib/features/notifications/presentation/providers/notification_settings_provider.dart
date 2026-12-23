import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/notification_settings.dart';
import '../../notifications_providers.dart';

final notificationSettingsProvider =
    AsyncNotifierProvider.autoDispose<NotificationSettingsNotifier, NotificationSettings>(
      NotificationSettingsNotifier.new,
    );

class NotificationSettingsNotifier extends AsyncNotifier<NotificationSettings> {
  int _pending = 0;

  @override
  FutureOr<NotificationSettings> build() {
    ref.watch(sessionTokenProvider);
    return ref.watch(notificationsRepositoryProvider).getSettings();
  }

  /// 화면을 먼저 바꾼다. 저장하지 못하면 서버의 값으로 되돌리고 AppException을 던진다.
  Future<void> change(NotificationSettingsChange change) async {
    final link = ref.keepAlive();
    final before = state.requireValue;
    state = AsyncData(before.apply(change));
    _pending++;
    try {
      final saved = await ref.read(notificationsRepositoryProvider).updateSettings(change);
      // 빠르게 여러 개를 눌렀으면 마지막 답만 쓴다. 앞의 답에는 뒤에 누른 것이 없을 수 있다
      if (_pending == 1) state = AsyncData(saved);
    } catch (_) {
      state = AsyncData(before);
      ref.invalidateSelf();
      rethrow;
    } finally {
      _pending--;
      link.close();
    }
  }
}
