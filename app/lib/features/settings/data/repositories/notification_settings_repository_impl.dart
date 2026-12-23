import 'package:dio/dio.dart';

import '../../../../core/network/dio_exception_mapper.dart';
import '../../domain/entities/notification_settings.dart';
import '../../domain/repositories/notification_settings_repository.dart';
import '../datasources/notification_settings_remote_data_source.dart';

class NotificationSettingsRepositoryImpl implements NotificationSettingsRepository {
  const NotificationSettingsRepositoryImpl(this._remote);

  final NotificationSettingsRemoteDataSource _remote;

  @override
  Future<NotificationSettings> get() => _guard(() async {
    final json = await _remote.get();
    final groups = <String, List<NotificationToggle>>{};
    for (final option in (json['options'] as List<dynamic>).cast<Map<String, dynamic>>()) {
      groups.putIfAbsent(option['group'] as String, () => []).add(_toggle(option));
    }
    return NotificationSettings(
      enabled: json['enabled'] as bool,
      groups: groups,
      interests: [for (final row in json['interests'] as List<dynamic>) _toggle(row as Map<String, dynamic>)],
      keywords: (json['keywords'] as List<dynamic>).cast<String>(),
    );
  });

  @override
  Future<void> setEnabled(bool enabled) => _guard(() => _remote.patch({'enabled': enabled}));

  @override
  Future<void> setOption(String code, bool enabled) => _guard(
    () => _remote.patch({
      'options': {code: enabled},
    }),
  );

  @override
  Future<void> setInterest(String code, bool enabled) => _guard(
    () => _remote.patch({
      'interests': {code: enabled},
    }),
  );

  @override
  Future<void> setKeywords(List<String> keywords) => _guard(() => _remote.patch({'keywords': keywords}));

  static NotificationToggle _toggle(Map<String, dynamic> json) =>
      (code: json['code'] as String, label: json['label'] as String, enabled: json['enabled'] as bool);

  Future<T> _guard<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (error, stackTrace) {
      Error.throwWithStackTrace(toAppException(error), stackTrace);
    }
  }
}
