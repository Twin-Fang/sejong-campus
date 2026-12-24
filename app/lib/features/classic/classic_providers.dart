import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/dio_provider.dart';
import 'data/datasources/classic_remote_data_source.dart';
import 'data/repositories/classic_repository_impl.dart';
import 'domain/repositories/classic_repository.dart';

final classicRepositoryProvider = Provider<ClassicRepository>(
  (ref) => ClassicRepositoryImpl(ClassicRemoteDataSource(ref.watch(dioProvider))),
);
