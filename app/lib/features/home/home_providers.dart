import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/data/calendar_data_source.dart';
import '../../core/network/dio_provider.dart';
import 'data/datasources/home_remote_data_source.dart';
import 'data/repositories/home_repository_impl.dart';
import 'domain/repositories/home_repository.dart';

final homeRepositoryProvider = Provider<HomeRepository>(
  (ref) => HomeRepositoryImpl(HomeRemoteDataSource(ref.watch(dioProvider)), CalendarDataSource(ref.watch(dioProvider))),
);
