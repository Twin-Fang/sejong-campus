import '../../../notice/domain/entities/notice.dart';

/// 저장한 공지. 실패하면 AppException을 던진다.
abstract interface class SavesRepository {
  /// 저장한 시각이 늦은 순.
  Future<List<Notice>> getSaves();

  Future<void> save(String id);

  Future<void> unsave(String id);
}
