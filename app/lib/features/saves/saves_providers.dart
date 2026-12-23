import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/dio_provider.dart';
import 'data/datasources/saves_remote_data_source.dart';
import 'data/repositories/saves_repository_impl.dart';
import 'domain/repositories/saves_repository.dart';

final savesRepositoryProvider = Provider<SavesRepository>(
  (ref) => SavesRepositoryImpl(SavesRemoteDataSource(ref.watch(dioProvider))),
);
