import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/dio_provider.dart';
import 'data/datasources/classroom_remote_data_source.dart';
import 'data/repositories/classroom_repository_impl.dart';
import 'domain/repositories/classroom_repository.dart';

final classroomRepositoryProvider = Provider<ClassroomRepository>(
  (ref) => ClassroomRepositoryImpl(ClassroomRemoteDataSource(ref.watch(dioProvider))),
);
