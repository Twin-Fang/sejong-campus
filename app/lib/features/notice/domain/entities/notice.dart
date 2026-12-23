import 'notice_category.dart';

enum NoticeStatus { current, expired, gone }

/// 공지 하나의 요약. 홈, 상세, 저장 목록이 같이 쓴다.
class Notice {
  const Notice({
    required this.id,
    required this.title,
    required this.category,
    required this.source,
    required this.organization,
    required this.postedAt,
    required this.applyStart,
    required this.applyEnd,
    required this.applyEndTime,
    required this.status,
    required this.url,
  });

  final String id;
  final String title;
  final NoticeCategory category;
  final String source;
  final String organization;
  final DateTime postedAt;
  final DateTime? applyStart;

  /// 신청 마감일. null은 마감이 없는 것이 아니라 원문에서 읽지 못한 것일 수 있다.
  final DateTime? applyEnd;

  /// 마감 시각(18:00). 원문에 날짜만 있으면 null이다.
  final String? applyEndTime;
  final NoticeStatus status;
  final String url;

  /// 목록의 줄에 적는 곳. 부서가 없으면 출처다.
  String get publisher => organization;
}
