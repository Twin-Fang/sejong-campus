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
    final quiet = json['quiet'] as Map<String, dynamic>;
    return NotificationSettings(
      enabled: json['enabled'] as bool,
      domains: [for (final row in json['domains'] as List<dynamic>) _domain(row as Map<String, dynamic>)],
      quiet: (
        enabled: quiet['enabled'] as bool,
        start: _parseTime(quiet['start'] as String),
        end: _parseTime(quiet['end'] as String),
      ),
      keywords: (json['keywords'] as List<dynamic>).cast<String>(),
    );
  });

  @override
  Future<void> setEnabled(bool enabled) => _guard(() => _remote.patch({'enabled': enabled}));

  @override
  Future<void> setDomain(String code, bool enabled) => _guard(
    () => _remote.patch({
      'domains': {code: enabled},
    }),
  );

  @override
  Future<void> setKinds(Map<String, bool> kinds, {String? enabledDomain}) => _guard(
    () => _remote.patch({
      'kinds': kinds,
      if (enabledDomain != null) 'domains': {enabledDomain: true},
    }),
  );

  @override
  Future<void> setQuiet(QuietHours quiet) => _guard(
    () => _remote.patch({
      'quiet': {'enabled': quiet.enabled, 'start': _timeText(quiet.start), 'end': _timeText(quiet.end)},
    }),
  );

  @override
  Future<void> setKeywords(List<String> keywords) => _guard(() => _remote.patch({'keywords': keywords}));

  static NotificationDomain _domain(Map<String, dynamic> json) => NotificationDomain(
    code: json['code'] as String,
    label: json['label'] as String,
    enabled: json['enabled'] as bool,
    kinds: [
      for (final kind in (json['kinds'] as List<dynamic>).cast<Map<String, dynamic>>())
        (code: kind['code'] as String, label: kind['label'] as String, enabled: kind['enabled'] as bool),
    ],
  );

  // 서버는 시각을 22:00처럼 준다
  static ClockTime _parseTime(String text) {
    final [hour, minute, ...] = text.split(':');
    return (hour: int.parse(hour), minute: int.parse(minute));
  }

  static String _timeText(ClockTime time) => '${_two(time.hour)}:${_two(time.minute)}';

  static String _two(int n) => '$n'.padLeft(2, '0');

  Future<T> _guard<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (error, stackTrace) {
      Error.throwWithStackTrace(toAppException(error), stackTrace);
    }
  }
}
