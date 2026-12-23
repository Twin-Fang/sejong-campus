import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/dio_provider.dart';
import 'data/datasources/review_remote_data_source.dart';
import 'data/repositories/review_repository_impl.dart';
import 'domain/repositories/review_repository.dart';

/// 인터페이스와 구현을 잇는 유일한 곳.
final reviewRepositoryProvider = Provider<ReviewRepository>(
  (ref) => ReviewRepositoryImpl(ReviewRemoteDataSource(ref.watch(dioProvider))),
);
