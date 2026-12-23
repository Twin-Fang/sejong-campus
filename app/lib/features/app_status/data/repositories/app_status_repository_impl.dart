import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../notice/data/repositories/guard_request.dart';
import '../../domain/entities/app_status.dart';
import '../../domain/repositories/app_status_repository.dart';
import '../datasources/app_status_remote_data_source.dart';
import '../models/app_status_model.dart';

class AppStatusRepositoryImpl implements AppStatusRepository {
  const AppStatusRepositoryImpl(this._remote);

  final AppStatusRemoteDataSource _remote;

  @override
  Future<AppStatus> getStatus() => guardRequest(
    () async =>
        appStatusFromJson(await _remote.getStatus(), defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android'),
  );

  @override
  Future<String> getInstalledVersion() async => (await PackageInfo.fromPlatform()).version;
}
