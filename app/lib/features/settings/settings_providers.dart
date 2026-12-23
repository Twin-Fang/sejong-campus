import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/dio_provider.dart';
import 'data/datasources/notification_settings_remote_data_source.dart';
import 'data/repositories/notification_settings_repository_impl.dart';
import 'domain/repositories/notification_settings_repository.dart';

final notificationSettingsRepositoryProvider = Provider<NotificationSettingsRepository>(
  (ref) => NotificationSettingsRepositoryImpl(NotificationSettingsRemoteDataSource(ref.watch(dioProvider))),
);

/// 앱 버전. 릴리스가 올리는 pubspec.yaml의 값이 원천이라 그 파일을 앱에 담아 읽는다.
final appVersionProvider = FutureProvider<String>((ref) async {
  final pubspec = await rootBundle.loadString('pubspec.yaml');
  return RegExp(r'^version: ([\d.]+)', multiLine: true).firstMatch(pubspec)![1]!;
});
