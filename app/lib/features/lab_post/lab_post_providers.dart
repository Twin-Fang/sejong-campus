import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/dio_provider.dart';
import 'data/datasources/lab_post_remote_data_source.dart';
import 'data/repositories/lab_post_repository_impl.dart';
import 'domain/repositories/lab_post_repository.dart';

final labPostRepositoryProvider = Provider<LabPostRepository>(
  (ref) => LabPostRepositoryImpl(LabPostRemoteDataSource(ref.watch(dioProvider))),
);
