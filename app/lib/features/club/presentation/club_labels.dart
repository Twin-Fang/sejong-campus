import '../../notice/presentation/notice_labels.dart';
import '../domain/entities/club.dart';

// 모집 기간을 화면 글로 바꾼다. 웹(web/lib/club.ts)과 같은 글이다.
String recruitLabel(ClubRecruit recruit) => switch (recruit.status) {
  RecruitStatus.upcoming => '${monthDay(recruit.startsOn)}부터 모집해요',
  RecruitStatus.closed => '마감됐어요',
  RecruitStatus.open => recruit.endsOn == null ? '언제든 지원할 수 있어요' : leftLabel(recruit.endsOn),
};

/// 마감이 사흘 안으로 남아 눈에 띄게 보일 모집인지.
bool isClosingSoon(ClubRecruit recruit) =>
    recruit.status == RecruitStatus.open && recruit.endsOn != null && daysLeft(recruit.endsOn!) <= 3;
