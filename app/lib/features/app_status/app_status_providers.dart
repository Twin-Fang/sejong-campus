import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/dio_provider.dart';
import 'data/datasources/app_status_remote_data_source.dart';
import 'data/repositories/app_status_repository_impl.dart';
import 'domain/repositories/app_status_repository.dart';

final appStatusRepositoryProvider = Provider<AppStatusRepository>(
  (ref) => AppStatusRepositoryImpl(AppStatusRemoteDataSource(ref.watch(dioProvider))),
);
