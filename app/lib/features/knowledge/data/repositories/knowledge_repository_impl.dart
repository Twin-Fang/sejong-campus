import '../../../notice/data/repositories/guard_request.dart';
import '../../domain/entities/knowledge.dart';
import '../../domain/repositories/knowledge_repository.dart';
import '../datasources/knowledge_remote_data_source.dart';
import '../datasources/knowledge_visit_data_source.dart';
import '../models/knowledge_model.dart';

class KnowledgeRepositoryImpl implements KnowledgeRepository {
  const KnowledgeRepositoryImpl(this._remote, this._visit);

  final KnowledgeRemoteDataSource _remote;
  final KnowledgeVisitDataSource _visit;

  @override
  Future<Knowledge> getKnowledge(String? memberId) => guardRequest(() async {
    final groups = groupsFromJson(await _remote.getActivity());
    return Knowledge(groups: groups, seenAt: await _visit.visit(DateTime.now(), memberId));
  });
}
