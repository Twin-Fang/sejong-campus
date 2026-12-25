import '../../../auth/domain/entities/avatar.dart';

/// 피드와 스토리에 보이는 학생. 전체 학번은 들어 있지 않다.
class FeedMember {
  const FeedMember({
    required this.id,
    required this.name,
    required this.admissionYear,
    required this.major,
    required this.avatar,
  });

  final String id;
  final String name;

  /// 학번 앞 두 자리. 학번이 아닌 아이디면 비어 있다.
  final String admissionYear;
  final String? major;
  final Avatar avatar;
}
