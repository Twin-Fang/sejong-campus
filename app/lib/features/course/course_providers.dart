import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/dio_provider.dart';
import 'data/datasources/course_remote_data_source.dart';
import 'data/repositories/course_repository_impl.dart';
import 'domain/repositories/course_repository.dart';

final courseRepositoryProvider = Provider<CourseRepository>(
  (ref) => CourseRepositoryImpl(CourseRemoteDataSource(ref.watch(dioProvider))),
);
