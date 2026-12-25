import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/dio_provider.dart';
import 'data/datasources/companion_data_source.dart';
import 'data/datasources/space_remote_data_source.dart';
import 'data/repositories/space_repository_impl.dart';
import 'domain/repositories/space_repository.dart';

final spaceRepositoryProvider = Provider<SpaceRepository>(
  (ref) => SpaceRepositoryImpl(SpaceRemoteDataSource(ref.watch(dioProvider)), const CompanionDataSource()),
);
