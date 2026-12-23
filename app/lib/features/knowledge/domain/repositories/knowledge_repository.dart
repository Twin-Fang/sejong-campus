import '../entities/knowledge.dart';

/// 내 브레인. 실패하면 AppException을 던진다.
abstract interface class KnowledgeRepository {
  /// 저장하거나 열어 본 공지. 읽을 때마다 [memberId] 학생의 방문 시각을 남긴다.
  Future<Knowledge> getKnowledge(String? memberId);
}
