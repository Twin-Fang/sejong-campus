import '../entities/notice_detail.dart';

/// 공지 상세를 가져오는 약속. 어디서 어떻게 가져오는지는 data 계층이 정한다.
abstract interface class NoticeRepository {
  /// [loggedIn]이면 내 판정을 함께 받는다. 실패하면 AppException을 던진다.
  Future<NoticeDetail> getNotice(String id, {required bool loggedIn});

  /// 공지를 열어 봤다는 기록. 실패해도 던지지 않는다.
  Future<void> recordView(String id);
}
