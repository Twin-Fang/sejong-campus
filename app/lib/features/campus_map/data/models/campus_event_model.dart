import '../../../notice/domain/entities/notice_category.dart';
import '../../domain/entities/campus_event.dart';

final _categories = {for (final category in NoticeCategory.values) category.name.toUpperCase(): category};

NoticeCategory _category(Object? code) => _categories[code] ?? NoticeCategory.general;

/// 서버의 CampusEventResponse. 지도에 없는 건물은 빼고, 남는 건물이 없으면 null이다.
CampusEvent? campusEventFromJson(Map<String, dynamic> json, Set<String> known) {
  final buildings = [
    for (final name in json['buildings'] as List<dynamic>)
      if (known.contains(name)) name as String,
  ];
  if (buildings.isEmpty) return null;
  final notice = json['notice'] as Map<String, dynamic>;
  return CampusEvent(
    id: notice['id'] as String,
    title: notice['title'] as String,
    category: _category(notice['category']),
    postedAt: notice['postedAt'] as String,
    buildings: buildings,
    start: json['start'] as String,
    end: json['end'] as String?,
    timeKnown: json['timeKnown'] as bool,
  );
}

/// 서버의 NoticeSummaryResponse 가운데 건물 상세가 쓰는 값.
BuildingNotice buildingNoticeFromJson(Map<String, dynamic> json) =>
    (id: json['id'] as String, title: json['title'] as String, category: _category(json['category']));
