import '../../../notice/domain/entities/notice.dart';
import '../../../notice/domain/entities/notice_category.dart';

const _soonDays = 3;

/// 저장한 공지를 화면의 세 구역으로 나눈다. 서버는 저장한 시각이 늦은 순으로만 준다.
({List<Notice> soon, Map<NoticeCategory, List<Notice>> categories, List<Notice> past}) groupSaves(
  List<Notice> rows,
  DateTime now,
) {
  final today = DateTime(now.year, now.month, now.day);
  bool isPast(Notice n) => n.status != NoticeStatus.current || (n.applyEnd?.isBefore(today) ?? false);
  bool isSoon(Notice n) => n.applyEnd != null && n.applyEnd!.difference(today).inDays <= _soonDays;
  final live = rows.where((n) => !isPast(n)).toList();
  final rest = live.where((n) => !isSoon(n)).toList();
  return (
    soon: live.where(isSoon).toList(),
    categories: {
      for (final category in NoticeCategory.values)
        if (rest.any((n) => n.category == category)) category: rest.where((n) => n.category == category).toList(),
    },
    past: rows.where(isPast).toList(),
  );
}
