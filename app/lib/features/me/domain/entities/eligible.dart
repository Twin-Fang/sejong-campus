import '../../../auth/domain/entities/profile.dart';
import '../../../notice/domain/entities/notice_category.dart';

/// 지금 지원할 수 있는 공지의 수와 먼저 볼 공지.
class Eligible {
  const Eligible({required this.count, required this.unlocks, required this.notices});

  final int count;

  /// 그 값을 넣으면 판정이 더 나오는 공지의 수.
  final Map<ProfileField, int> unlocks;

  /// 점수가 높은 순으로 5건까지 온다.
  final List<EligibleNotice> notices;
}

/// [eligible]이 false면 확인이 필요한 공지다. [matched]와 [unknown]은 맞는 조건과 확인할 조건의 글이다.
typedef EligibleNotice = ({
  String id,
  String title,
  NoticeCategory category,
  DateTime? applyEnd,
  bool eligible,
  List<String> matched,
  List<String> unknown,
});
