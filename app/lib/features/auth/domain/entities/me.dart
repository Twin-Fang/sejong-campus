import '../../../notice/domain/entities/notice_category.dart';
import 'profile.dart';

/// 로그인한 학생.
class Me {
  const Me({
    required this.id,
    required this.name,
    required this.major,
    required this.grade,
    required this.enrollmentStatus,
    required this.interests,
    required this.careerGoal,
    required this.sessionExpiresAt,
    required this.remainingToday,
    required this.credit,
    required this.profile,
  });

  final String id;
  final String name;

  /// 학과, 학년, 재학 상태는 학교 포털에 없으면 null이다.
  final String? major;
  final String? grade;
  final String? enrollmentStatus;
  final List<NoticeCategory> interests;
  final String careerGoal;
  final DateTime sessionExpiresAt;

  /// 남은 크레딧으로 할 수 있는 질문 수.
  final int remainingToday;

  /// 남은 크레딧. 크레딧이 생기기 전 버전의 서버는 주지 않아 null이다.
  final int? credit;

  /// 학생이 직접 적은 값. 안 적은 항목은 들어 있지 않다.
  final Map<ProfileField, ProfileEntry> profile;
}
