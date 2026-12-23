import '../entities/notice.dart';
import '../entities/notice_category.dart';

/// 공지를 가져오는 약속. 어디서 어떻게 가져오는지는 data 계층이 정한다.
abstract interface class NoticeRepository {
  /// 최신순. [category]가 null이면 모든 분류를 가져온다. 실패하면 AppException을 던진다.
  Future<List<Notice>> getNotices({NoticeCategory? category});
}
