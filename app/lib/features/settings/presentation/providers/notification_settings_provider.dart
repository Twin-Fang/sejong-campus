import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_provider.dart';
import '../../domain/entities/notification_settings.dart';
import '../../domain/repositories/notification_settings_repository.dart';
import '../../settings_providers.dart';

/// 로그인한 학생의 알림 설정. 로그인하지 않았으면 null이다.
final notificationSettingsProvider =
    AsyncNotifierProvider.autoDispose<NotificationSettingsNotifier, NotificationSettings?>(
      NotificationSettingsNotifier.new,
    );

class NotificationSettingsNotifier extends AsyncNotifier<NotificationSettings?> {
  NotificationSettingsRepository get _repository => ref.read(notificationSettingsRepositoryProvider);

  @override
  Future<NotificationSettings?> build() async {
    if (ref.watch(sessionTokenProvider) == null) return null;
    return ref.watch(notificationSettingsRepositoryProvider).get();
  }

  Future<void> setEnabled(bool enabled) =>
      _change((settings) => settings.withEnabled(enabled), () => _repository.setEnabled(enabled));

  Future<void> setOption(String code, bool enabled) =>
      _change((settings) => settings.withOption(code, enabled), () => _repository.setOption(code, enabled));

  Future<void> setInterest(String code, bool enabled) =>
      _change((settings) => settings.withInterest(code, enabled), () => _repository.setInterest(code, enabled));

  Future<void> setKeywords(List<String> keywords) =>
      _change((settings) => settings.withKeywords(keywords), () => _repository.setKeywords(keywords));

  /// 화면을 먼저 바꾸고, 서버에 반영하지 못하면 서버의 값을 다시 받고 AppException을 던진다.
  Future<void> _change(
    NotificationSettings Function(NotificationSettings settings) change,
    Future<void> Function() send,
  ) async {
    final settings = state.value;
    if (settings == null) return;
    final link = ref.keepAlive();
    state = AsyncData(change(settings));
    try {
      await send();
    } catch (_) {
      ref.invalidateSelf();
      rethrow;
    } finally {
      link.close();
    }
  }
}
