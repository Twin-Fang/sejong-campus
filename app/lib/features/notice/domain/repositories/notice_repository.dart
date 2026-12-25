import '../entities/notice.dart';
import '../entities/notice_category.dart';
import '../entities/notice_detail.dart';

typedef NoticePage = ({List<Notice> items, bool hasMore});

/// 공지를 가져오는 약속. 어디서 어떻게 가져오는지는 data 계층이 정한다.
abstract interface class NoticeRepository {
  /// 최신순의 한 쪽. [page]는 0부터이고 [category]가 null이면 모든 분류를 가져온다. 실패하면 AppException을 던진다.
  Future<NoticePage> getNotices({NoticeCategory? category, required int page});

  /// [loggedIn]이면 내 판정을 함께 받는다. 실패하면 AppException을 던진다.
  Future<NoticeDetail> getNotice(String id, {required bool loggedIn});

  /// 지금 신청할 수 있는 비슷한 공지를 가까운 순으로 최대 3개 준다. 실패하면 AppException을 던진다.
  Future<List<Notice>> getSimilar(String id);

  /// 공지를 열어 봤다는 기록. 실패해도 던지지 않는다.
  Future<void> recordView(String id);
}
