import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/dio_provider.dart';
import 'data/datasources/evaluation_remote_data_source.dart';
import 'data/repositories/evaluation_repository_impl.dart';
import 'domain/repositories/evaluation_repository.dart';

/// 인터페이스와 구현을 잇는 유일한 곳.
final evaluationRepositoryProvider = Provider<EvaluationRepository>(
  (ref) => EvaluationRepositoryImpl(EvaluationRemoteDataSource(ref.watch(dioProvider))),
);
