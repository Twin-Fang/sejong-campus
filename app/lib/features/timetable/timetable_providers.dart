import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/dio_provider.dart';
import 'data/datasources/timetable_remote_data_source.dart';
import 'data/repositories/timetable_repository_impl.dart';
import 'domain/repositories/timetable_repository.dart';

final timetableRepositoryProvider = Provider<TimetableRepository>(
  (ref) => TimetableRepositoryImpl(TimetableRemoteDataSource(ref.watch(dioProvider))),
);
