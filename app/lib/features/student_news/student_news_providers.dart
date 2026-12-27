import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/dio_provider.dart';
import 'data/datasources/student_news_remote_data_source.dart';
import 'data/repositories/student_news_repository_impl.dart';
import 'domain/repositories/student_news_repository.dart';

final studentNewsRepositoryProvider = Provider<StudentNewsRepository>(
  (ref) => StudentNewsRepositoryImpl(StudentNewsRemoteDataSource(ref.watch(dioProvider))),
);
