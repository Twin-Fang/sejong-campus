import '../../../home/domain/entities/home_layout.dart';
import '../../../notice/domain/entities/notice_category.dart';
import 'avatar.dart';
import 'introduction.dart';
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
    this.freeQuestions = 0,
    required this.profile,
    required this.communityConsented,
    required this.admissionYear,
    this.avatar = gateFace,
    this.introduction,
    this.profileHidden = false,
    this.homeLayout,
    this.searchable = true,
    this.appAdmin = false,
    this.gpaFromSchool = false,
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

  /// 무료 질문과 남은 크레딧으로 할 수 있는 질문 수.
  final int remainingToday;

  /// 남은 크레딧. 크레딧이 생기기 전 버전의 서버는 주지 않아 null이다.
  final int? credit;

  /// [remainingToday] 가운데 오늘 남은 무료 질문 수.
  final int freeQuestions;

  /// 지원 자격을 확인할 때 쓰는 값. 없는 항목은 들어 있지 않다.
  final Map<ProfileField, ProfileEntry> profile;

  /// 커뮤니티 이용 규칙과 공개되는 항목에 동의했다.
  final bool communityConsented;

  /// 입학 연도 두 자리. 이 값이 생기기 전 버전의 서버는 주지 않아 비어 있다.
  final String admissionYear;

  final ProfileFace avatar;

  /// 아직 꾸미지 않았으면 null이다.
  final Introduction? introduction;

  /// 관리자가 프로필을 가려서, 공개를 켜도 다른 학생에게 보이지 않는다.
  final bool profileHidden;

  /// 아직 홈을 꾸미지 않았으면 null이다.
  final HomeLayout? homeLayout;

  /// 다른 학생이 학번이나 이름으로 나를 찾을 수 있다.
  final bool searchable;

  /// 앱에서 관리 기능을 쓰도록 등록한 학생이다. 메뉴를 보일 때만 쓰고, 권한은 요청마다 서버가 확인한다.
  final bool appAdmin;

  /// 평점이 학교에서 받은 성적으로 채운 값이다. 본인이 고쳤으면 거짓이다.
  final bool gpaFromSchool;
}
