import '../../../notice/domain/entities/notice_category.dart';

/// 저장하거나 열어 본 공지 하나. [short]는 그래프에 적는 짧은 이름, [at]은 저장하거나 열어 본 시각이다.
class KnowledgeNotice {
  const KnowledgeNotice({
    required this.id,
    required this.title,
    required this.short,
    required this.category,
    required this.saved,
    required this.at,
    required this.applyEnd,
  });

  final String id;
  final String title;
  final String short;
  final NoticeCategory category;
  final bool saved;
  final DateTime at;

  /// 신청 마감일. null은 원문에서 읽지 못한 것이다.
  final DateTime? applyEnd;

  KnowledgeNotice copyWith({required bool saved}) =>
      KnowledgeNotice(id: id, title: title, short: short, category: category, saved: saved, at: at, applyEnd: applyEnd);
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

  Knowledge withSaved(String id, bool saved) => Knowledge(
    seenAt: seenAt,
    groups: [
      for (final group in groups)
        KnowledgeGroup(
          category: group.category,
          chosen: group.chosen,
          notices: [for (final notice in group.notices) notice.id == id ? notice.copyWith(saved: saved) : notice],
        ),
    ],
  );
}
