import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/dio_provider.dart';
import 'data/datasources/knowledge_remote_data_source.dart';
import 'data/datasources/knowledge_visit_data_source.dart';
import 'data/repositories/knowledge_repository_impl.dart';
import 'domain/repositories/knowledge_repository.dart';

final knowledgeRepositoryProvider = Provider<KnowledgeRepository>(
  (ref) => KnowledgeRepositoryImpl(KnowledgeRemoteDataSource(ref.watch(dioProvider)), const KnowledgeVisitDataSource()),
);
