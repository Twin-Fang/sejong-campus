import '../../meet/presentation/meet_labels.dart' show fullDay;
import '../../notice/presentation/notice_labels.dart';
import '../domain/entities/student_news.dart';

// 웹(web/lib/studentNews.ts)과 같은 글이다.

/// 포스터를 받는 주소. 볼 수 있는 학생에게만 준다.
String posterPath(String id, String posterId) => '/api/student-news/$id/posters/$posterId';

/// "별빛천문회", "총학생회", "22학번 컴퓨터공학과 가나다".
String hostName(StudentNewsHost host) {
  final (:club, :group, :member) = host;
  if (club?.name ?? group?.name case final name?) return name;
  if (member == null) return '세종캠퍼스';
  return [if (member.admissionYear.isNotEmpty) '${member.admissionYear}학번', ?member.major, member.name].join(' ');
}

String hostRole(StudentNewsHost host) => switch (host) {
  (club: _?, group: _, member: _) => '동아리',
  (club: _, group: final group?, member: _) => group.kind,
  (club: _, group: _, member: _?) => '학생',
  _ => '서비스',
};

/// 올린 동아리나 단체의 공식 계정. 학생이나 세종캠퍼스가 올렸으면 null이다.
String? hostAccountId(StudentNewsHost host) => host.club?.id ?? host.group?.id;

/// "총학생회 · 내가 올렸어요". 실제로 올린 학생은 같은 단체를 맡은 학생에게만 온다.
String mineHostText(MyStudentNews it) => [
  hostName(it.news.host),
  if (it.uploader case (:final name, :final me)) '${me ? '내가' : '$name 님이'} 올렸어요',
].join(' · ');

String _dated(DateTime at) => '${fullDay(seoulTime(at).toIso8601String())} ${clockText(at)}';

/// "12월 30일 (수) 19:00 ~ 21:00". 날이 다르면 끝에도 날짜를 적는다.
String periodText(StudentNewsContent it) {
  final isSameDay = daysLeft(seoulTime(it.endsAt), seoulTime(it.startsAt)) == 0;
  return '${_dated(it.startsAt)} ~ ${isSameDay ? clockText(it.endsAt) : _dated(it.endsAt)}';
}

/// 목록에서 제목 위에 보인다: "12월 31일까지", "오늘 21:00까지", "내일 19:00".
String shortText(StudentNewsContent it) {
  if (it.hasEnded) return '끝났어요';
  if (!it.hasStarted) return whenText(it.startsAt);
  return isToday(it.endsAt) ? '오늘 ${clockText(it.endsAt)}까지' : '${lastDay(it)}까지';
}

/// 하나를 볼 때 때 아래에 보인다. 끝났으면 null이다.
String? leftText(StudentNewsContent it) {
  if (it.hasEnded) return null;
  final days = daysLeft(seoulTime(it.hasStarted ? it.endsAt : it.startsAt));
  if (it.hasStarted) return days == 0 ? '오늘 끝나요' : '$days일 뒤에 끝나요';
  return days == 0 ? '오늘 해요' : '$days일 뒤에 해요';
}

String lastDay(StudentNewsContent it) => monthDay(seoulTime(it.endsAt));

enum NewsTone { good, hot, plain }

/// 내가 올린 소식의 상태와 그 설명.
({String label, NewsTone tone, String about}) stateOf(MyStudentNews it) {
  final content = it.news.content, reason = it.reason;
  return switch (it.status) {
    StudentNewsStatus.pending => (
      label: '확인하고 있어요',
      tone: NewsTone.plain,
      about: '확인하고 나면 알려 드려요. 그동안 다른 학생에게는 보이지 않아요.',
    ),
    StudentNewsStatus.rejected => (label: '돌려보냈어요', tone: NewsTone.hot, about: reason ?? ''),
    StudentNewsStatus.hidden => (
      label: '내려갔어요',
      tone: reason == null ? NewsTone.plain : NewsTone.hot,
      about: reason ?? '올린 사람이 내린 소식이에요.',
    ),
    StudentNewsStatus.approved when content.hasEnded => (
      label: '끝났어요',
      tone: NewsTone.plain,
      about: '${lastDay(content)}에 목록에서 내려갔어요.',
    ),
    StudentNewsStatus.approved => (
      label: '올라갔어요',
      tone: NewsTone.good,
      about: switch (it.edit) {
        null => '${lastDay(content)}까지 목록에 보여요.',
        (content: _, reason: null) => '고친 내용을 확인하고 있어요. 그동안 고치기 전 소식이 보여요.',
        (content: _, reason: final reason?) => '고친 내용은 돌려보냈어요. $reason 고치기 전 소식은 그대로 보여요.',
      },
    ),
  };
}

/// 목록의 한 줄에 보이는 것. 확인하는 중이거나 끝났으면 때를 적는다.
String mineAbout(MyStudentNews it) => switch (it) {
  MyStudentNews(status: StudentNewsStatus.rejected || StudentNewsStatus.hidden) => stateOf(it).about,
  MyStudentNews(isLive: true, edit: (content: _, reason: null)) => '고친 내용을 확인하고 있어요',
  MyStudentNews(isLive: true, edit: _?) => '고친 내용을 돌려보냈어요',
  _ => periodText(it.news.content),
};
