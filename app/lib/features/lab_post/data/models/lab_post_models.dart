import '../../../community/data/models/community_models.dart';
import '../../../community/domain/entities/post.dart';
import '../../domain/entities/lab_post.dart';

const _states = {'NOT_YET': RecruitState.notYet, 'OPEN': RecruitState.open, 'CLOSED': RecruitState.closed};

LabPost labPostFromJson(Map<String, dynamic> json) => LabPost(
  id: json['id'] as String,
  type: LabPostType.values.byName((json['type'] as String).toLowerCase()),
  title: json['title'] as String,
  professorId: json['professorKey'] as String?,
  professorName: json['professorName'] as String,
  departments: (json['departments'] as List).cast<String>(),
  researchField: json['researchField'] as String,
  targets: [for (final code in json['targets'] as List) LabTarget.values.byName((code as String).toLowerCase())],
  startsOn: DateTime.tryParse(json['startsOn'] as String? ?? ''),
  endsOn: DateTime.tryParse(json['endsOn'] as String? ?? ''),
  state: _states[json['state']],
  author: json['author'] as String,
  commentCount: json['commentCount'] as int,
  createdAt: DateTime.parse(json['createdAt'] as String),
);

LabPostDetail labPostDetailFromJson(Map<String, dynamic> json) => LabPostDetail(
  post: labPostFromJson(json['post'] as Map<String, dynamic>),
  content: json['content'] as String,
  applyMethod: json['applyMethod'] as String,
  mine: json['mine'] as bool,
  files: listFromJson(json['files'] as List, attachmentFromJson),
);

/// 고칠 때는 [display]가 없다. 서버는 홍보 글에 모집 대상, 기간, 지원 방법을 받지 않는다.
Map<String, Object?> labPostDraftToJson(LabPostDraft draft, [AuthorDisplay? display]) {
  final isRecruit = draft.type == LabPostType.recruit;
  return {
    'type': draft.type.name.toUpperCase(),
    'title': draft.title,
    'content': draft.content,
    'professorKey': draft.professorId,
    'researchField': draft.researchField,
    'targets': [
      if (isRecruit)
        for (final target in draft.targets) target.name.toUpperCase(),
    ],
    'startsOn': isRecruit ? _date(draft.startsOn) : null,
    'endsOn': isRecruit ? _date(draft.endsOn) : null,
    'applyMethod': isRecruit ? draft.applyMethod : '',
    'fileIds': draft.fileIds,
    'authorDisplay': ?display?.name.toUpperCase(),
  };
}

String? _date(DateTime? day) => day?.toIso8601String().substring(0, 10);
