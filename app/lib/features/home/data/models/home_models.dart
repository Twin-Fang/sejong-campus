import '../../../notice/data/models/notice_model.dart';
import '../../domain/entities/home_data.dart';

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

/// 서버의 RecommendationResponse.
Recommendation recommendationFromJson(Map<String, dynamic> json) => Recommendation(
  notice: noticeFromJson(json['notice'] as Map<String, dynamic>),
  verdict: verdictFromCode(json['verdict'])!,
  why: json['why'] as String,
);

/// 서버의 ExternalRecommendationResponse.
ContestPick pickFromJson(Map<String, dynamic> json) =>
    ContestPick(notice: noticeFromJson(json['notice'] as Map<String, dynamic>), why: json['why'] as String);

/// 서버의 LabPostSummaryResponse.
LabRecruit labRecruitFromJson(Map<String, dynamic> json) {
  final endsOn = json['endsOn'] as String?;
  return LabRecruit(
    id: json['id'] as String,
    title: json['title'] as String,
    professor: json['professorName'] as String,
    endsOn: endsOn == null ? null : DateTime.parse(endsOn),
  );
}
