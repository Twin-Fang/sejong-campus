import '../entities/knowledge.dart';
import '../entities/knowledge_detail.dart';

/// 내 지식. 실패하면 AppException을 던진다.
abstract interface class KnowledgeRepository {
  /// 저장하거나 열어 본 공지. 읽을 때마다 방문 시각을 남긴다.
  Future<Knowledge> getKnowledge();

  Future<KnowledgeDetail> getDetail(String id);

  Future<void> setSaved(String id, bool saved);
}
