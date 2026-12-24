import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/data/calendar_data_source.dart';
import '../../core/network/dio_provider.dart';
import 'data/datasources/me_remote_data_source.dart';
import 'data/repositories/me_repository_impl.dart';
import 'domain/repositories/me_repository.dart';

final meRepositoryProvider = Provider<MeRepository>(
  (ref) => MeRepositoryImpl(MeRemoteDataSource(ref.watch(dioProvider)), CalendarDataSource(ref.watch(dioProvider))),
);
