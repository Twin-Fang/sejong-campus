// 내 브레인의 묶음과 요약. web/lib/knowledge.ts, KnowledgePanel.tsx와 같은 규칙이다.
import '../../../auth/domain/entities/profile.dart';
import '../../../notice/domain/entities/notice.dart';
import '../../../notice/domain/entities/notice_category.dart';
import '../../../notice/domain/entities/notice_detail.dart';
import 'knowledge.dart';

enum Lens {
  interest('관심'),
  fit('지원 자격'),
  docs('낼 서류'),
  due('마감');

  const Lens(this.label);

  final String label;

  /// 공지 상세를 받아야 묶을 수 있는 기준.
  bool get needsDetail => this == fit || this == docs;
}

enum Shape {
  net('그물'),
  col('갈래');

  const Shape(this.label);

  final String label;
}

class Hub {
  const Hub({
    required this.id,
    required this.label,
    required this.ids,
    this.category,
    this.iconPath,
    this.on = false,
    this.dash = false,
    this.sub,
    this.need,
  });

  final String id;
  final String label;
  final List<String> ids;

  /// 분야 묶음이면 분야, 아니면 [iconPath]가 있다.
  final NoticeCategory? category;
  final String? iconPath;

  /// 크림슨 아이콘.
  final bool on;

  /// 점선.
  final bool dash;
  final String? sub;

  /// 내가 값을 넣으면 풀리는 묶음이면 그 항목.
  final ProfileField? need;
}

/// 여러 곳에 함께 낼 수 있는 서류. 공지마다 따로 쓰는 신청서는 여기에 넣지 않는다.
const _reusable = ['성적증명서', '재학증명서', '가족관계증명서', '이력서', '자기소개서', '포트폴리오', '통장 사본', '어학 성적'];

List<String> reusableOf(List<String> submissions) {
  String squeeze(String text) => text.replaceAll(' ', '');
  return [
    for (final name in _reusable)
      if (submissions.any((submission) => squeeze(submission).contains(squeeze(name)))) name,
  ];
}

int daysLeft(DateTime applyEnd, DateTime today) => DateTime.utc(
  applyEnd.year,
  applyEnd.month,
  applyEnd.day,
).difference(DateTime.utc(today.year, today.month, today.day)).inDays;

/// 마감됐거나 원문이 사라진 공지.
bool isClosed(KnowledgeNotice notice, DateTime today, NoticeDetail? detail) {
  final applyEnd = notice.applyEnd;
  return (detail?.notice ?? notice.notice).status != NoticeStatus.current ||
      (applyEnd != null && daysLeft(applyEnd, today) < 0) ||
      detail?.applyState == ApplyState.closed;
}

String dueText(DateTime? applyEnd, DateTime today) {
  if (applyEnd == null) return '원문 확인';
  final left = daysLeft(applyEnd, today);
  if (left < 0) return '마감됐어요';
  return left == 0 ? '오늘까지' : '$left일 남음';
}

// 공지 상세의 판정 문구와 같은 기준으로, 내가 값을 넣으면 풀리는 공지를 따로 모은다
Set<String> _fitKeys(NoticeDetail detail) {
  if (detail.verdict == Verdict.eligible) return const {'fit-yes'};
  if (detail.verdict == Verdict.notEligible) return const {'fit-no'};
  // 지원 대상이 아닌 프로그램은 점수를 넣어도 풀리지 않아 보지 않는다
  final needs = {
    for (final group in detail.eligibility)
      if (group.verdict != Verdict.notEligible)
        for (final c in group.conditions)
          if (c.result == ConditionResult.unknown && (c.basis ?? '').isEmpty)
            if (c.field == 'GPA') 'fit-gpa' else if (c.field == 'LANGUAGE') 'fit-language',
  };
  return needs.isEmpty ? const {'fit-check'} : needs;
}

List<Hub> hubsOf(Lens lens, Knowledge knowledge, Map<String, NoticeDetail> details, DateTime today) {
  List<String> ids(Iterable<KnowledgeNotice> rows) => [for (final row in rows) row.id];
  if (lens == Lens.interest) {
    return [
      for (final group in knowledge.groups)
        Hub(
          id: 'cat-${group.category.name}',
          label: group.category.label,
          category: group.category,
          ids: ids(group.notices),
          on: group.chosen,
          dash: !group.chosen,
          sub: group.chosen ? null : '자주 열어 봤어요',
        ),
    ];
  }
  final live = [
    for (final notice in knowledge.notices)
      // 상세를 받지 못한 공지는 조건도 서류도 알 수 없어 묶지 않는다
      if (!lens.needsDetail || details.containsKey(notice.id))
        if (!isClosed(notice, today, details[notice.id])) notice,
  ];
  final List<Hub> hubs;
  switch (lens) {
    case Lens.due:
      Hub group(String id, String label, bool Function(int? left) keep, {bool on = false}) => Hub(
        id: id,
        label: label,
        iconPath: 'M12 4a8 8 0 1 0 0 16 8 8 0 0 0 0-16zM12 7.5V12l3 2',
        on: on,
        ids: ids(live.where((n) => keep(n.applyEnd == null ? null : daysLeft(n.applyEnd!, today)))),
      );
      hubs = [
        group('due-today', '오늘', (d) => d == 0, on: true),
        group('due-week', '7일 안', (d) => d != null && d > 0 && d <= 7, on: true),
        group('due-later', '그 뒤', (d) => d != null && d > 7),
        group('due-unknown', '마감일은 원문에', (d) => d == null),
      ];
    case Lens.fit:
      const unknown = 'M9 9.2a3 3 0 1 1 4.3 2.7c-.8.4-1.3 1-1.3 1.9M12 17.6v.1';
      final keys = {
        for (final notice in live)
          if (details[notice.id] case final detail?) notice.id: _fitKeys(detail),
      };
      List<String> by(String key) => ids(live.where((n) => keys[n.id]?.contains(key) ?? false));
      hubs = [
        Hub(id: 'fit-yes', label: '지원할 수 있어요', iconPath: 'M5 12.5l4.5 4.5L19 7.5', on: true, ids: by('fit-yes')),
        Hub(id: 'fit-gpa', label: '평점 넣기', iconPath: unknown, dash: true, need: ProfileField.gpa, ids: by('fit-gpa')),
        Hub(
          id: 'fit-language',
          label: '어학 점수 넣기',
          iconPath: unknown,
          dash: true,
          need: ProfileField.language,
          ids: by('fit-language'),
        ),
        Hub(id: 'fit-check', label: '원문에서 확인', iconPath: unknown, ids: by('fit-check')),
        Hub(id: 'fit-no', label: '대상이 아니에요', iconPath: 'M7 7l10 10M17 7L7 17', ids: by('fit-no')),
      ];
    case Lens.docs:
      const doc = 'M7 3h7l4 4v14H7zM14 3v4h4M10 12h5M10 16h5';
      final docs = {for (final n in live) n.id: reusableOf(details[n.id]?.submissions ?? const [])};
      final shared = <Hub>[];
      for (final name in _reusable) {
        final found = ids(live.where((n) => docs[n.id]!.contains(name)));
        if (found.isEmpty) continue;
        shared.add(
          Hub(
            id: 'doc-$name',
            label: name,
            iconPath: doc,
            on: true,
            sub: found.length > 1 ? '함께 써요' : null,
            ids: found,
          ),
        );
      }
      final rest = live.where((n) => !shared.any((hub) => hub.ids.contains(n.id))).toList();
      bool listed(KnowledgeNotice n) => details[n.id]?.submissions.isNotEmpty ?? false;
      hubs = [
        ...shared,
        Hub(id: 'doc-own', label: '따로 내는 서류', iconPath: doc, ids: ids(rest.where(listed))),
        Hub(id: 'doc-none', label: '서류 안내 없음', iconPath: doc, ids: ids(rest.where((n) => !listed(n)))),
      ];
    case Lens.interest:
      throw StateError('위에서 처리했다');
  }
  return [
    for (final hub in hubs)
      if (hub.ids.isNotEmpty) hub,
  ];
}

/// 패널 맨 위의 굵은 한 줄.
String headline(Lens lens, List<Hub> hubs, int noticeCount) {
  int count(String id) => hubs.where((h) => h.id == id).fold(0, (sum, h) => sum + h.ids.length);
  switch (lens) {
    case Lens.interest:
      if (hubs.isEmpty) return '';
      final top = hubs.reduce((a, b) => b.ids.length > a.ids.length ? b : a);
      return top.ids.isEmpty ? '' : '${top.label}에 ${top.ids.length}건으로 가장 많이 모였어요.';
    case Lens.fit:
      final need = {for (final h in hubs.where((h) => h.need != null)) ...h.ids}.length;
      if (need > 0) return '내 점수를 넣으면 $need건을 더 확인해 드려요.';
      final yes = count('fit-yes');
      return yes > 0 ? '$yes건에 지원할 수 있어요.' : '지원 조건을 공지마다 확인했어요.';
    case Lens.docs:
      final shared = hubs.where((h) => h.on).toList();
      if (shared.isEmpty) return '공지마다 낼 서류를 모았어요.';
      final places = {for (final h in shared) ...h.ids}.length;
      return '서류 ${shared.length}가지를 준비하면 $places곳에 낼 수 있어요.';
    case Lens.due:
      final today = count('due-today');
      final week = today + count('due-week');
      if (today > 0) return '오늘 마감이 $today건이에요.';
      if (week > 0) return '7일 안에 $week건이 마감해요.';
      return noticeCount > 0 ? '급하게 마감하는 공지는 없어요.' : '';
  }
}
