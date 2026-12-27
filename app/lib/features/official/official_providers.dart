import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/dio_provider.dart';
import 'data/datasources/official_remote_data_source.dart';
import 'data/repositories/official_repository_impl.dart';
import 'domain/repositories/official_repository.dart';

final officialRepositoryProvider = Provider<OfficialRepository>(
  (ref) => OfficialRepositoryImpl(OfficialRemoteDataSource(ref.watch(dioProvider))),
);
