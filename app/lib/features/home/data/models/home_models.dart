import '../../../auth/domain/entities/profile.dart';
import '../../../notice/data/models/notice_model.dart';
import '../../domain/entities/home_data.dart';

/// 서버의 OpenNoticeResponse.
ClosingNotice closingFromJson(Map<String, dynamic> json) => ClosingNotice(
  noticeFromJson(json['notice'] as Map<String, dynamic>),
  (json['departments'] as List<dynamic>?)?.cast<String>(),
);

/// 서버의 CampusEventResponse.
CampusEvent eventFromJson(Map<String, dynamic> json) => CampusEvent(
  notice: noticeFromJson(json['notice'] as Map<String, dynamic>),
  buildings: (json['buildings'] as List<dynamic>).cast<String>(),
  start: json['start'] as String,
  end: json['end'] as String?,
  timeKnown: json['timeKnown'] as bool,
);

/// 서버의 UpcomingNoticeResponse.
UpcomingNotice upcomingFromJson(Map<String, dynamic> json) => UpcomingNotice(
  name: json['name'] as String,
  url: json['url'] as String,
  postedDates: [for (final date in json['postedDates'] as List<dynamic>) DateTime.parse(date as String)],
);

/// 서버의 RecommendationResponse. 조건은 앞의 셋만 미리 보인다.
Recommendation recommendationFromJson(Map<String, dynamic> json) => Recommendation(
  notice: noticeFromJson(json['notice'] as Map<String, dynamic>),
  verdict: verdictFromCode(json['verdict'])!,
  why: json['why'] as String,
  preview: [
    for (final c in (json['conditions'] as List<dynamic>).take(3)) conditionFromJson(c as Map<String, dynamic>),
  ],
);

/// 서버의 ExternalRecommendationResponse.
ContestPick pickFromJson(Map<String, dynamic> json) =>
    ContestPick(notice: noticeFromJson(json['notice'] as Map<String, dynamic>), why: json['why'] as String);

/// 서버의 ActivityResponse 가운데 홈의 요약에 쓰는 값.
Activity activityFromJson(Map<String, dynamic> json) {
  final unlocks = json['unlocks'] as Map<String, dynamic>;
  return Activity(
    eligibleNow: json['eligibleNow'] as int,
    saved: json['saved'] as int,
    closingThisWeek: json['closingThisWeek'] as int,
    unlocks: {for (final field in ProfileField.values) field: unlocks[field.name] as int},
    groups: [
      for (final group in json['byCategory'] as List<dynamic>)
        (category: categoryFromCode(group['code'] as String), count: (group['notices'] as List<dynamic>).length),
    ],
  );
}
