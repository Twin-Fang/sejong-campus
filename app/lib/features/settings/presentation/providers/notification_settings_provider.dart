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
      _change((settings) => settings.copyWith(enabled: enabled), () => _repository.setEnabled(enabled));

  Future<void> setDomain(String code, bool enabled) => _change(
    (settings) => settings.withDomain(code, (domain) => domain.withEnabled(enabled)),
    () => _repository.setDomain(code, enabled),
  );

  /// 묶음이 꺼져 있으면 하나를 켤 때 묶음도 켜고, 함께 켜지면 안 되는 나머지는 끈다.
  Future<void> setKind(String domainCode, String code, bool enabled) async {
    final domain = state.value?.domains.where((it) => it.code == domainCode).firstOrNull;
    if (domain == null) return;
    final kinds = domain.enabled ? {code: enabled} : {for (final kind in domain.kinds) kind.code: kind.code == code};
    await _change(
      (settings) => settings.withDomain(domainCode, (domain) => domain.withEnabled(true).withKinds(kinds)),
      () => _repository.setKinds(kinds, enabledDomain: domain.enabled ? null : domainCode),
    );
  }

  Future<void> setQuiet(QuietHours quiet) =>
      _change((settings) => settings.copyWith(quiet: quiet), () => _repository.setQuiet(quiet));

  Future<void> setKeywords(List<String> keywords) =>
      _change((settings) => settings.copyWith(keywords: keywords), () => _repository.setKeywords(keywords));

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
