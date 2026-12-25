import '../../../notice/domain/entities/notice.dart';
import '../../../notice/domain/entities/notice_detail.dart';

/// 건물에서 열리는 행사. [start]와 [end]는 2026-12-22T14:00이거나 2026-12-22꼴이다.
class CampusEvent {
  const CampusEvent({
    required this.notice,
    required this.buildings,
    required this.start,
    required this.end,
    required this.timeKnown,
  });

  final Notice notice;
  final List<String> buildings;
  final String start;
  final String? end;
  final bool timeKnown;
}

/// 지금 신청할 수 있는 글. [total]은 고른 분야의 전체 수이고 [rows]는 받은 만큼이다.
class OpenPage {
  const OpenPage(this.rows, this.total);

  final List<Notice> rows;
  final int total;
}

/// 곧 올라올 공지. [postedDates]는 지난 게시일이고 최근 것부터다.
class UpcomingNotice {
  const UpcomingNotice({required this.id, required this.name, required this.postedDates});

  /// 가장 최근에 올라온 공지의 번호다.
  final String id;
  final String name;
  final List<DateTime> postedDates;
}

/// 나에게 맞는 공지. 판정은 지원할 수 있거나 확인이 필요한 것만 온다.
class Recommendation {
  const Recommendation({required this.notice, required this.verdict, required this.why});

  final Notice notice;
  final Verdict verdict;
  final String why;
}

/// 학교 밖 공모전이나 대외활동 하나. 지원 자격은 판정하지 않는다.
class ContestPick {
  const ContestPick({required this.notice, required this.why});

  final Notice notice;
  final String why;
}

/// 지금 모집하는 연구실 글 하나.
class LabRecruit {
  const LabRecruit({required this.id, required this.title, required this.professor, required this.endsOn});

  final String id;
  final String title;
  final String professor;
  final DateTime? endsOn;
}

enum PickKind {
  contest(
    label: '공모전',
    sub: '링커리어와 데이콘에서 골랐어요. 지원 조건은 원문에서 확인해 주세요.',
    wait: '나에게 맞는 공모전을 고르고 있어요. 오늘 처음이면 10초쯤 걸려요.',
    empty: '내 전공이나 관심 분야에 맞는 공모전이 올라오면 여기에 보여요.',
    failed: '지금은 공모전을 불러오지 못했어요. 잠시 뒤 다시 시도해 주세요.',
  ),
  activity(
    label: '대외활동',
    sub: '링커리어에서 골랐어요. 지원 조건은 원문에서 확인해 주세요.',
    wait: '나에게 맞는 대외활동을 고르고 있어요. 오늘 처음이면 10초쯤 걸려요.',
    empty: '내 전공이나 관심 분야에 맞는 대외활동이 올라오면 여기에 보여요.',
    failed: '지금은 대외활동을 불러오지 못했어요. 잠시 뒤 다시 시도해 주세요.',
  );

  const PickKind({
    required this.label,
    required this.sub,
    required this.wait,
    required this.empty,
    required this.failed,
  });

  final String label;
  final String sub;
  final String wait;
  final String empty;
  final String failed;
}

/// 학사일정 한 줄. [saved]가 있으면 저장한 공지의 마감이다.
class ScheduleRow {
  const ScheduleRow({required this.title, required this.from, required this.to, this.saved});

  final String title;
  final DateTime from;
  final DateTime to;
  final Notice? saved;
}
