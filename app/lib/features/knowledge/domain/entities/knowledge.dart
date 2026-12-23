import '../../../notice/domain/entities/notice.dart';
import '../../../notice/domain/entities/notice_category.dart';

/// 저장하거나 열어 본 공지 하나. [short]는 그래프에 적는 짧은 이름, [at]은 저장하거나 열어 본 시각이다.
class KnowledgeNotice {
  const KnowledgeNotice({required this.notice, required this.short, required this.saved, required this.at});

  final Notice notice;
  final String short;

  /// 받을 때의 저장 여부. 화면은 저장 목록을 먼저 본다.
  final bool saved;
  final DateTime at;

  String get id => notice.id;
  String get title => notice.title;
  NoticeCategory get category => notice.category;
  DateTime? get applyEnd => notice.applyEnd;
}

/// 분야 하나. [chosen]이 거짓이면 고르지 않았지만 자주 열어 본 분야다.
class KnowledgeGroup {
  const KnowledgeGroup({required this.category, required this.chosen, required this.notices});

  final NoticeCategory category;
  final bool chosen;
  final List<KnowledgeNotice> notices;
}

class Knowledge {
  const Knowledge({required this.groups, this.seenAt});

  final List<KnowledgeGroup> groups;

  /// 지난 방문 시각. 처음이면 null이다.
  final DateTime? seenAt;

  List<KnowledgeNotice> get notices => [for (final group in groups) ...group.notices];

  bool isFresh(KnowledgeNotice notice) => seenAt == null || notice.at.isAfter(seenAt!);
}
