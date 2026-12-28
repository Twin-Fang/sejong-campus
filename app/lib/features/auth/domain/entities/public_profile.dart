import 'avatar.dart';
import 'introduction.dart';

/// 다른 학생에게 보이는 프로필. 전체 학번, 성적, 하고 싶은 일은 들어 있지 않다.
class PublicProfile {
  const PublicProfile({
    required this.name,
    required this.admissionYear,
    required this.major,
    required this.interests,
    required this.introduction,
    required this.avatar,
  });

  final String name;

  /// 학번 앞 두 자리. 학번이 아닌 아이디면 비어 있다.
  final String admissionYear;
  final String? major;

  /// 관심 분야의 화면 이름.
  final List<String> interests;
  final Introduction introduction;
  final ProfileFace avatar;
}
