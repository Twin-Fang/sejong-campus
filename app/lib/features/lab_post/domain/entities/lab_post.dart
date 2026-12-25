import '../../../community/domain/entities/attachment.dart';

enum LabPostType { recruit, promotion }

enum LabTarget { undergraduate, master, doctor }

/// 서버가 서울 날짜로 정한다. 마감일 당일은 모집 중이다.
enum RecruitState { notYet, open, closed }

/// 연구실 모집 목록의 글 하나. 커뮤니티 글에 연구실 정보가 붙은 것이라 [id]는 커뮤니티 글의 번호다.
class LabPost {
  const LabPost({
    required this.id,
    required this.type,
    required this.title,
    required this.professorId,
    required this.professorName,
    required this.departments,
    required this.researchField,
    required this.targets,
    required this.startsOn,
    required this.endsOn,
    required this.state,
    required this.author,
    required this.commentCount,
    required this.createdAt,
  });

  final String id;
  final LabPostType type;
  final String title;

  /// 교수가 지금 교수 목록에 없으면 null이다.
  final String? professorId;
  final String professorName;
  final List<String> departments;
  final String researchField;
  final List<LabTarget> targets;
  final DateTime? startsOn;

  /// 없으면 상시 모집이다.
  final DateTime? endsOn;

  /// 홍보 글이면 null이다.
  final RecruitState? state;
  final String author;
  final int commentCount;
  final DateTime createdAt;
}

class LabPostDetail {
  const LabPostDetail({
    required this.post,
    required this.content,
    required this.applyMethod,
    required this.mine,
    required this.files,
  });

  final LabPost post;
  final String content;
  final String applyMethod;
  final bool mine;
  final List<Attachment> files;
}

/// 목록을 고르는 조건. 빈 글이나 null이면 걸지 않는다.
typedef LabPostFilter = ({
  String query,
  String department,
  LabTarget? target,
  LabPostType? type,
  String? professorId,
  bool openOnly,
});

/// 글쓰기 화면에서 적은 것. 고칠 때 [professorId]가 null이면 서버가 연구실을 그대로 둔다.
typedef LabPostDraft = ({
  LabPostType type,
  String title,
  String content,
  String? professorId,
  String researchField,
  Set<LabTarget> targets,
  DateTime? startsOn,
  DateTime? endsOn,
  String applyMethod,
  List<String> fileIds,
});
