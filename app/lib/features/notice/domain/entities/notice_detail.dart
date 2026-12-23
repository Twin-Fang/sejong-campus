import 'notice.dart';

enum ApplyState { open, notYet, closed }

enum Verdict {
  eligible('지원할 수 있어요'),
  check('확인이 필요해요'),
  notEligible('지원 대상이 아니에요');

  const Verdict(this.label);

  final String label;
}

enum ConditionResult {
  match('맞아요'),
  mismatch('달라요'),
  unknown('확인 필요');

  const ConditionResult(this.label);

  final String label;
}

/// 지원 조건 하나. 로그인 전에는 [result]와 [basis]가 null이다.
class Condition {
  const Condition({required this.field, required this.text, required this.evidence, this.result, this.basis});

  /// 서버의 조건 종류(GRADE, GPA, LANGUAGE 등).
  final String field;
  final String text;

  /// 원문에서 그 조건을 말하는 문장.
  final String evidence;
  final ConditionResult? result;

  /// 무엇과 견줬는지("내가 적은 평점 3.8 기준").
  final String? basis;
}

/// 프로그램마다 한 묶음. 공지에 바로 붙은 조건뿐이면 [program]이 null인 묶음 하나다.
class ProgramEligibility {
  const ProgramEligibility({required this.program, required this.verdict, required this.conditions});

  final String? program;
  final Verdict? verdict;
  final List<Condition> conditions;
}

/// 행사 때. [start]와 [end]는 2026-12-22T14:00이거나 2026-12-22꼴이다.
class NoticeEvent {
  const NoticeEvent({required this.start, required this.end, required this.timeKnown});

  final String start;
  final String? end;
  final bool timeKnown;
}

class NoticePlace {
  const NoticePlace({required this.text, required this.buildings});

  final String text;
  final List<String> buildings;
}

/// 같은 공지가 지난번에 올라온 글.
class PastPost {
  const PastPost({required this.id, required this.title, required this.postedAt});

  final String id;
  final String title;
  final DateTime postedAt;
}

class NoticeDetail {
  const NoticeDetail({
    required this.notice,
    required this.analyzed,
    required this.applyState,
    required this.event,
    required this.place,
    required this.eligibility,
    required this.submissions,
    required this.pastPosts,
    required this.verdict,
  });

  final Notice notice;

  /// false면 아직 원문에서 조건을 뽑지 않았다. 조건이 없다고 말하면 안 된다.
  final bool analyzed;
  final ApplyState applyState;
  final NoticeEvent? event;
  final NoticePlace? place;
  final List<ProgramEligibility> eligibility;
  final List<String> submissions;

  /// 최근 것부터 3건까지. 학교 게시판 글만 온다.
  final List<PastPost> pastPosts;

  /// 로그인했고 신청이 끝나지 않았을 때의 판정.
  final Verdict? verdict;
}
