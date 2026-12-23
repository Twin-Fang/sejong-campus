import '../../../notice/data/models/notice_model.dart';
import '../../domain/entities/knowledge.dart';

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
List<KnowledgeGroup> groupsFromJson(Map<String, dynamic> json) => [
  for (final group in (json['byCategory'] as List<dynamic>).cast<Map<String, dynamic>>())
    KnowledgeGroup(
      category: categoryFromCode(group['code'] as String),
      chosen: group['chosen'] as bool,
      notices: [for (final item in (group['notices'] as List<dynamic>).cast<Map<String, dynamic>>()) _notice(item)],
    ),
];

KnowledgeNotice _notice(Map<String, dynamic> item) {
  final notice = noticeFromJson(item['notice'] as Map<String, dynamic>);
  return KnowledgeNotice(
    notice: notice,
    short: _shortTitle(notice.title),
    saved: item['kind'] == 'SAVED',
    at: DateTime.parse(item['at'] as String),
  );
}
