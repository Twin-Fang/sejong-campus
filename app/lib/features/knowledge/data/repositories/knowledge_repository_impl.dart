import 'package:dio/dio.dart';

import '../../../../core/network/dio_exception_mapper.dart';
import '../../domain/entities/knowledge.dart';
import '../../domain/entities/knowledge_detail.dart';
import '../../domain/repositories/knowledge_repository.dart';
import '../datasources/knowledge_remote_data_source.dart';
import '../datasources/knowledge_visit_data_source.dart';
import '../models/knowledge_model.dart';

class KnowledgeRepositoryImpl implements KnowledgeRepository {
  const KnowledgeRepositoryImpl(this._remote, this._visit);

  final KnowledgeRemoteDataSource _remote;
  final KnowledgeVisitDataSource _visit;

  @override
  Future<Knowledge> getKnowledge() => _guard(() async {
    final groups = groupsFromJson(await _remote.getActivity());
    return Knowledge(groups: groups, seenAt: await _visit.visit(DateTime.now()));
  });

  @override
  Future<KnowledgeDetail> getDetail(String id) => _guard(() async {
    // 판정만 실패해도 상세는 보여 준다
    final mine = _remote.getEligibility(id).then<Map<String, dynamic>?>((json) => json, onError: (Object _) => null);
    final notice = await _remote.getNotice(id);
    return detailFromJson(notice, await mine);
  });

  @override
  Future<void> setSaved(String id, bool saved) => _guard(() => saved ? _remote.putSave(id) : _remote.deleteSave(id));

  Future<T> _guard<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (error, stackTrace) {
      Error.throwWithStackTrace(toAppException(error), stackTrace);
    }
  }
}
