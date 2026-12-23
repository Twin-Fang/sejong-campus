import '../../../notice/domain/entities/notice_category.dart';
import '../../domain/entities/knowledge.dart';
import '../../domain/entities/knowledge_detail.dart';

const _shortLength = 12;
final _headTags = RegExp(r'^(\s*\[[^\]]*\])+\s*');

// 그래프에 적는 짧은 이름: 앞의 [부서] 머리말을 빼고 줄인다
String _shortTitle(String title) {
  final rest = title.replaceFirst(_headTags, '');
  final text = rest.isEmpty ? title : rest;
  if (text.runes.length <= _shortLength) return text;
  return '${String.fromCharCodes(text.runes.take(_shortLength)).trimRight()}…';
}

/// 서버의 MyActivityResponse.
List<KnowledgeGroup> groupsFromJson(Map<String, dynamic> json) {
  final codes = {for (final category in NoticeCategory.values) category.name.toUpperCase(): category};
  return [
    for (final group in (json['byCategory'] as List<dynamic>).cast<Map<String, dynamic>>())
      _group(group, codes[group['code']] ?? NoticeCategory.general),
  ];
}

KnowledgeGroup _group(Map<String, dynamic> json, NoticeCategory category) => KnowledgeGroup(
  category: category,
  chosen: json['chosen'] as bool,
  notices: [
    for (final item in (json['notices'] as List<dynamic>).cast<Map<String, dynamic>>()) _notice(item, category),
  ],
);

KnowledgeNotice _notice(Map<String, dynamic> item, NoticeCategory category) {
  final notice = item['notice'] as Map<String, dynamic>;
  final title = notice['title'] as String;
  final applyEnd = notice['applyEnd'] as String?;
  return KnowledgeNotice(
    id: notice['id'] as String,
    title: title,
    short: _shortTitle(title),
    category: category,
    saved: item['kind'] == 'SAVED',
    at: DateTime.parse(item['at'] as String),
    applyEnd: applyEnd == null ? null : DateTime.parse(applyEnd),
  );
}

/// 서버의 NoticeDetailResponse와, 내 판정(받지 못했으면 null).
KnowledgeDetail detailFromJson(Map<String, dynamic> notice, Map<String, dynamic>? mine) {
  final applyClosed = notice['applyState'] == 'CLOSED';
  // 신청이 끝난 공지는 판정을 보이지 않는다
  final judged = applyClosed ? null : mine;
  final programs = (judged?['programs'] ?? notice['eligibility']) as List<dynamic>;
  return KnowledgeDetail(
    closed: applyClosed || notice['status'] != 'CURRENT',
    analyzed: notice['analyzed'] as bool? ?? true,
    verdict: switch (judged?['verdict']) {
      'ELIGIBLE' => Verdict.eligible,
      'CHECK' => Verdict.check,
      'NOT_ELIGIBLE' => Verdict.notEligible,
      _ => null,
    },
    conditions: [
      for (final program in programs.cast<Map<String, dynamic>>())
        for (final condition in (program['conditions'] as List<dynamic>).cast<Map<String, dynamic>>())
          KnowledgeCondition(
            field: condition['type'] as String,
            text: condition['text'] as String,
            program: program['program'] as String?,
            result: switch (condition['result']) {
              'MATCH' => ConditionResult.match,
              'MISMATCH' => ConditionResult.mismatch,
              'UNKNOWN' => ConditionResult.unknown,
              _ => null,
            },
            basis: condition['basis'] as String?,
          ),
    ],
    submissions: (notice['submissions'] as List<dynamic>).cast<String>(),
  );
}
