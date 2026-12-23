import '../../../notice/domain/entities/notice_category.dart';

/// 캠퍼스 건물에서 열리는 행사.
class CampusEvent {
  const CampusEvent({
    required this.id,
    required this.title,
    required this.category,
    required this.postedAt,
    required this.buildings,
    required this.start,
    required this.end,
    required this.timeKnown,
  });

  final String id;
  final String title;
  final NoticeCategory category;

  /// 2026-12-22 꼴.
  final String postedAt;

  /// 열리는 건물 이름. 하나 이상이다.
  final List<String> buildings;

  /// 시각을 알면 2026-12-22T14:00, 모르면 2026-12-22 꼴. 서울 시각이다.
  final String start;
  final String? end;
  final bool timeKnown;
}

/// 건물에 걸린 공지.
typedef BuildingNotice = ({String id, String title, NoticeCategory category});

/// 서버가 준 지도의 내용.
class CampusData {
  const CampusData({required this.events, required this.noticeCounts});

  /// 서버가 준 순서 그대로다.
  final List<CampusEvent> events;

  /// 건물 이름마다의 공지 수.
  final Map<String, int> noticeCounts;

  /// 서울의 지금 시각으로 진행 중과 다가오는 행사를 가른다. 날짜만 있는 시작일은 그날 0시부터 진행 중이다.
  /// 받아 둔 사이에도 행사가 시작하므로 그릴 때마다 부른다.
  ({List<CampusEvent> now, List<CampusEvent> upcoming}) split() {
    final seoul = DateTime.now().toUtc().add(const Duration(hours: 9)).toIso8601String().substring(0, 16);
    bool started(CampusEvent event) => event.start.compareTo(seoul) <= 0;
    return (now: events.where(started).toList(), upcoming: events.where((event) => !started(event)).toList());
  }
}

String _clock(String iso) => iso.substring(11, 16);

String _monthDay(String iso) => '${int.parse(iso.substring(5, 7))}월 ${int.parse(iso.substring(8, 10))}일';

/// 진행 중인 행사의 때: "16:00까지".
String eventWhen(CampusEvent event) {
  final end = event.end;
  return event.timeKnown && end != null && end.length > 10 ? '${_clock(end)}까지' : '시간 미정';
}

/// 다가오는 행사의 때: "12월 24일 15:00".
String eventStart(CampusEvent event) =>
    event.timeKnown && event.start.length > 10 ? '${_monthDay(event.start)} ${_clock(event.start)}' : '시간 미정';

String postedLabel(String postedAt) => '${_monthDay(postedAt)} 게시';
