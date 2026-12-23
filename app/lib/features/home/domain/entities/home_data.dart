import '../../../auth/domain/entities/profile.dart';
import '../../../notice/domain/entities/notice.dart';
import '../../../notice/domain/entities/notice_category.dart';
import '../../../notice/domain/entities/notice_detail.dart';

/// 오늘 마감하는 공지. 학과 게시판의 글이면 [departments]가 그 학과들이고, 아니면 null이다.
class ClosingNotice {
  const ClosingNotice(this.notice, this.departments);

  final Notice notice;
  final List<String>? departments;

  /// 학과 글은 그 학과 학생에게만 보인다.
  bool isFor(String? major) => departments == null || departments!.contains(major);
}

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

/// 곧 올라올 공지. [postedDates]는 지난 게시일이고 최근 것부터다. [url]은 가장 최근 글의 원문이다.
class UpcomingNotice {
  const UpcomingNotice({required this.name, required this.url, required this.postedDates});

  final String name;
  final String url;
  final List<DateTime> postedDates;
}

/// 나에게 맞는 공지. 판정은 지원할 수 있거나 확인이 필요한 것만 온다.
class Recommendation {
  const Recommendation({required this.notice, required this.verdict, required this.why, required this.preview});

  final Notice notice;
  final Verdict verdict;
  final String why;
  final List<Condition> preview;
}

/// 학교 밖 공모전이나 대외활동 하나. 지원 자격은 판정하지 않는다.
class ContestPick {
  const ContestPick({required this.notice, required this.why});

  final Notice notice;
  final String why;
}

enum PickKind {
  contest(
    title: '학교 밖 공모전',
    sub: '링커리어와 데이콘에서 골랐어요. 지원 조건은 원문에서 확인해 주세요.',
    wait: '나에게 맞는 공모전을 고르고 있어요. 오늘 처음이면 10초쯤 걸려요.',
    empty: '내 전공이나 관심 분야에 맞는 공모전이 올라오면 여기에 보여요.',
    failed: '지금은 공모전을 불러오지 못했어요. 잠시 뒤 다시 시도해 주세요.',
  ),
  activity(
    title: '학교 밖 대외활동',
    sub: '링커리어에서 골랐어요. 지원 조건은 원문에서 확인해 주세요.',
    wait: '나에게 맞는 대외활동을 고르고 있어요. 오늘 처음이면 10초쯤 걸려요.',
    empty: '내 전공이나 관심 분야에 맞는 대외활동이 올라오면 여기에 보여요.',
    failed: '지금은 대외활동을 불러오지 못했어요. 잠시 뒤 다시 시도해 주세요.',
  );

  const PickKind({
    required this.title,
    required this.sub,
    required this.wait,
    required this.empty,
    required this.failed,
  });

  final String title;
  final String sub;
  final String wait;
  final String empty;
  final String failed;
}

/// 내 브레인의 요약.
class Activity {
  const Activity({
    required this.eligibleNow,
    required this.saved,
    required this.closingThisWeek,
    required this.unlocks,
    required this.groups,
  });

  final int eligibleNow;
  final int saved;
  final int closingThisWeek;

  /// 그 값을 넣으면 판정이 더 나오는 공지의 수.
  final Map<ProfileField, int> unlocks;
  final List<({NoticeCategory category, int count})> groups;
}

/// 학사일정 한 줄. [saved]가 있으면 저장한 공지의 마감이다.
class ScheduleRow {
  const ScheduleRow({required this.title, required this.from, required this.to, this.saved});

  final String title;
  final DateTime from;
  final DateTime to;
  final Notice? saved;
}
