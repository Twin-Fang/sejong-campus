import '../../community/presentation/community_labels.dart';
import '../../meet/presentation/meet_labels.dart' show fullDay;
import '../../notice/presentation/notice_labels.dart';
import '../domain/entities/club.dart';
import '../domain/entities/club_activity.dart';
import '../domain/entities/club_event_form.dart';
import '../domain/entities/club_office.dart';

// 모집 기간을 화면 글로 바꾼다. 웹(web/lib/club.ts)과 같은 글이다.
String recruitLabel(ClubRecruit recruit) => switch (recruit.status) {
  RecruitStatus.upcoming => '${recruitStart(recruit)}부터 모집해요',
  RecruitStatus.closed => '마감됐어요',
  RecruitStatus.open => switch (recruit.endsOn) {
    null => '언제든 지원할 수 있어요',
    final day when daysLeft(day) == 0 && recruit.endsTime != null => '오늘 ${recruit.endsTime}까지예요',
    final day => leftLabel(day),
  },
};

/// "1월 3일", 0시가 아니면 "1월 3일 18:00".
String recruitStart(RecruitPeriod it) =>
    [monthDay(it.startsOn), if (it.startsTime != '00:00') ?it.startsTime].join(' ');

/// "1월 3일 18:00", 시각이 없는 글은 "1월 3일".
String recruitEnd(DateTime endsOn, String? endsTime) => [monthDay(endsOn), ?endsTime].join(' ');

/// "1월 5일 00:00".
String turnTime(DateTime at) => '${monthDay(seoulTime(at))} ${clockText(at)}';

/// 가입 신청 받기의 지금 상태를 풀어 쓴다. 운영진([isStaff])은 켜거나 기한을 늘릴 수 없어 방법을 빼고 적는다.
String acceptingAbout(ClubInvite invite, {bool isStaff = false}) {
  final changesAt = invite.changesAt;
  if (invite.isAccepting) return changesAt == null ? '직접 끌 때까지 신청을 받아요.' : '모집 기간에 맞춰 저절로 켜지고 꺼져요.';
  if (changesAt != null) return '${turnTime(changesAt)}에 저절로 켜져요.';
  if (!invite.isEnded) return '켜면 같은 링크로 다시 받을 수 있어요.';
  return '지금 열린 모집이 없어서 꺼져 있어요.${isStaff ? '' : ' 기한을 늘리거나 직접 켜면 다시 받아요.'}';
}

/// 붙여 넣은 글에서 학번을 나눈다. 줄, 쉼표, 띄어쓰기로 나눈 것을 모두 받는다.
List<String> studentIdsOf(String text) => {...text.split(RegExp(r'[\s,;]+')).where((id) => id.isNotEmpty)}.toList();

/// 부원을 넣은 결과. 줄마다 하나씩 보인다.
List<String> addedLines(ClubMembersAdded result) => [
  if (result.added.isNotEmpty) '${result.added.length}명을 부원으로 넣었어요.',
  if (result.already.isNotEmpty) '이미 부원이에요: ${result.already.join(', ')}',
  if (result.unknown.isNotEmpty) '세종캠퍼스에 가입하면 넣을 수 있어요: ${result.unknown.join(', ')}',
];

/// 마감이 사흘 안으로 남아 눈에 띄게 보일 모집인지.
bool isClosingSoon(ClubRecruit recruit) =>
    recruit.status == RecruitStatus.open && recruit.endsOn != null && daysLeft(recruit.endsOn!) <= 3;

/// 모집 기간: "12월 20일 ~ 12월 28일 18:00", 끝나는 날이 없으면 "언제든 지원할 수 있어요".
String recruitPeriod(RecruitPeriod it) =>
    it.endsOn == null ? '언제든 지원할 수 있어요' : '${recruitStart(it)} ~ ${recruitEnd(it.endsOn!, it.endsTime)}';

/// 가입을 신청한 때: "오늘 14:20에 신청했어요".
String requestedText(DateTime at) => '${whenText(at)}에 신청했어요';

/// "서누리 님", "3명".
String joinNames(List<ClubJoinRequest> requests) =>
    requests.length == 1 ? '${requests.first.name} 님' : '${requests.length}명';

/// "12분 전에 지원했어요", "방금 지원했어요".
String didAgo(DateTime at, String did) {
  final when = ago(at);
  return '$when${when == '방금' ? '' : '에'} $did';
}

/// "1월 4일 (월) 18:30".
String _dayClock(DateTime at) => '${fullDay(seoulTime(at).toIso8601String())} ${clockText(at)}';

/// "1월 4일 (월) 18:30 ~ 20:00".
String eventTimeText(ClubEvent event) {
  final ClubEvent(:startsAt, :endsAt) = event;
  if (endsAt == null) return _dayClock(startsAt);
  final isSameDay = daysLeft(seoulTime(endsAt), seoulTime(startsAt)) == 0;
  return '${_dayClock(startsAt)} ~ ${isSameDay ? clockText(endsAt) : _dayClock(endsAt)}';
}

/// 목록에서 행사의 지금 상태. [isTodo]면 내가 답할 일이 남았다.
({String label, bool isTodo}) eventState(ClubEvent event) {
  if (event.canceled) return (label: '취소한 행사예요', isTodo: false);
  if (event.status == ClubEventStatus.pending) return (label: '함께할지 알려 주세요', isTodo: true);
  if (event.isApplied) {
    return switch (event.myApplication?.payment?.status) {
      ClubPaymentStatus.unpaid => (label: '참가비를 보내 주세요', isTodo: true),
      ClubPaymentStatus.again => (label: '송금 캡처를 다시 올려 주세요', isTodo: true),
      ClubPaymentStatus.waiting => (label: '신청했어요 · 참가비 확인 전', isTodo: false),
      ClubPaymentStatus.paid => (label: '신청했어요 · 참가비를 냈어요', isTodo: false),
      null => (label: '신청했어요', isTodo: false),
    };
  }
  return switch (event.myAttending) {
    null when event.answerOpen => (label: event.form == null ? '참석하는지 알려 주세요' : '참석 신청서를 써 주세요', isTodo: true),
    null => (label: '', isTodo: false),
    true => (label: '참석해요', isTodo: false),
    false => (label: '참석하지 않아요', isTodo: false),
  };
}

String pollEndText(ClubPoll poll) => poll.closed
    ? '마감됐어요'
    : poll.closesAt == null
    ? '마감이 따로 없어요'
    : '${_dayClock(poll.closesAt!)}까지';

/// 할 일 한 줄의 글과 주소.
({String title, String about, String path}) taskText(String clubId, ClubTask task) {
  final base = '/clubs/$clubId';
  return switch (task.type) {
    ClubTaskType.guide => (title: task.title!, about: '세종캠퍼스에서 새 안내를 보냈어요', path: '$base/manage/guides/${task.id}'),
    ClubTaskType.rosterConfirm => (title: '내 명부 정보', about: '맞는지 확인해 주세요', path: '$base/roster/me'),
    ClubTaskType.pollAnswer => (title: task.title!, about: '투표에 답해 주세요', path: '$base/polls/${task.id}'),
    ClubTaskType.eventInvitation => (title: task.title!, about: '함께 여는 행사에 초대받았어요', path: '$base/events/${task.id}'),
    ClubTaskType.eventAnswer => (title: task.title!, about: '참석하는지 알려 주세요', path: '$base/events/${task.id}'),
  };
}

/// 지원한 학생에게 보이는 결과.
String resultLabel(RecruitDecision? result) => switch (result) {
  null => '확인하고 있어요',
  RecruitDecision.accepted => '합격했어요',
  RecruitDecision.rejected => '아쉽지만 함께하지 못해요',
};

/// 지원한 학생의 학년: "2학년". 모르면 null이다.
String? gradeText(String? grade) => grade == null || grade.isEmpty ? null : '$grade학년';
