import '../../domain/entities/notice.dart';
import '../../domain/entities/notice_category.dart';
import '../../domain/entities/notice_detail.dart';

final _categories = NoticeCategory.values.asNameMap();

/// 서버의 분류 코드(SCHOLARSHIP). 앱이 모르는 코드는 일반으로 본다.
NoticeCategory categoryFromCode(String code) => _categories[code.toLowerCase()] ?? NoticeCategory.general;

const _verdicts = {'ELIGIBLE': Verdict.eligible, 'CHECK': Verdict.check, 'NOT_ELIGIBLE': Verdict.notEligible};
const _applyStates = {'OPEN': ApplyState.open, 'NOT_YET': ApplyState.notYet, 'CLOSED': ApplyState.closed};

Verdict? verdictFromCode(Object? code) => _verdicts[code];

/// 서버의 NoticeSummaryResponse.
Notice noticeFromJson(Map<String, dynamic> json) => Notice(
  id: json['id'] as String,
  title: json['title'] as String,
  category: categoryFromCode(json['category'] as String),
  source: json['source'] as String,
  organization: json['organization'] as String? ?? json['source'] as String,
  postedAt: DateTime.parse(json['postedAt'] as String),
  applyStart: _date(json['applyStart']),
  applyEnd: _date(json['applyEnd']),
  applyEndTime: json['applyEndTime'] as String?,
  status: NoticeStatus.values.byName((json['status'] as String).toLowerCase()),
  url: json['url'] as String,
);

/// 서버의 Eligibility.Condition. 공지 상세의 조건에는 result와 basis가 없다.
Condition conditionFromJson(Map<String, dynamic> json) => Condition(
  field: json['type'] as String,
  text: json['text'] as String,
  evidence: json['evidence'] as String,
  result: ConditionResult.values.asNameMap()[(json['result'] as String?)?.toLowerCase()],
  basis: json['basis'] as String?,
);

/// 서버의 NoticeDetailResponse에, 로그인했으면 EligibilityResponse의 판정을 얹는다.
NoticeDetail noticeDetailFromJson(Map<String, dynamic> json, Map<String, dynamic>? mine) {
  final applyState = _applyStates[json['applyState']]!;
  // 신청이 끝난 공지는 판정을 보이지 않는다
  final judged = applyState == ApplyState.closed ? null : mine;
  final event = json['event'] as Map<String, dynamic>?;
  final place = json['place'] as Map<String, dynamic>?;
  return NoticeDetail(
    notice: noticeFromJson(json),
    analyzed: json['analyzed'] as bool,
    applyState: applyState,
    event: event == null
        ? null
        : NoticeEvent(
            start: event['start'] as String,
            end: event['end'] as String?,
            timeKnown: event['timeKnown'] as bool,
          ),
    place: place == null
        ? null
        : NoticePlace(text: place['text'] as String, buildings: (place['buildings'] as List).cast<String>()),
    eligibility: [
      for (final row in (judged?['programs'] ?? json['eligibility']) as List)
        ProgramEligibility(
          program: row['program'] as String?,
          verdict: verdictFromCode(row['verdict']),
          conditions: [for (final c in row['conditions'] as List) conditionFromJson(c as Map<String, dynamic>)],
        ),
    ],
    submissions: (json['submissions'] as List).cast<String>(),
    pastPosts: [
      for (final post in json['pastPosts'] as List)
        PastPost(
          id: post['id'] as String,
          title: post['title'] as String,
          postedAt: DateTime.parse(post['publishedAt'] as String),
        ),
    ],
    verdict: verdictFromCode(judged?['verdict']),
  );
}

DateTime? _date(Object? value) => value == null ? null : DateTime.parse(value as String);
