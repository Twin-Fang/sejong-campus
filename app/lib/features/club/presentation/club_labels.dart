import '../../notice/presentation/notice_labels.dart';
import '../domain/entities/club.dart';

// 모집 기간을 화면 글로 바꾼다. 웹(web/lib/club.ts)과 같은 글이다.
String recruitLabel(ClubRecruit recruit) => switch (recruit.status) {
  RecruitStatus.upcoming => '${monthDay(recruit.startsOn)}부터 모집해요',
  RecruitStatus.closed => '마감됐어요',
  RecruitStatus.open => recruit.endsOn == null ? '언제든 지원할 수 있어요' : leftLabel(recruit.endsOn),
};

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
