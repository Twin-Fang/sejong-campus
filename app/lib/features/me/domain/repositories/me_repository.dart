import '../../../notice/domain/entities/notice_category.dart';
import '../entities/academic.dart';
import '../entities/competency.dart';
import '../entities/credit.dart';
import '../entities/eligible.dart';
import '../entities/invite.dart';
import '../entities/mission.dart';
import '../entities/school_record.dart';
import '../entities/timetable.dart';

/// 내 정보 화면의 값. 실패하면 AppException을 던진다. 프로필, 로그아웃, 탈퇴는 AuthRepository에 있다.
abstract interface class MeRepository {
  Future<Eligible> getEligible();

  Future<void> addInterest(NoticeCategory category);

  /// 마지막 하나는 뺄 수 없다.
  Future<void> removeInterest(NoticeCategory category);

  Future<Academic> getAcademic();

  /// 포털 비밀번호를 확인하고 성적과 시간표를 지금 받는다. 처음이면 동의도 남긴다. 비밀번호는 서버가 암호화해 저장한다.
  Future<Academic> receiveAcademic(String password);

  /// 서버가 받아 둔 성적과 시간표도 지운다.
  Future<void> withdrawAcademicConsent();

  /// 학교 접속이 끊겼으면 까닭이 SCHOOL_LOGIN_REQUIRED인 AppException을 던진다. [getCurrentGrades]도 같다.
  Future<SchoolFinance> getFinance();

  Future<CurrentGrades> getCurrentGrades();

  /// 졸업 요건을 받지 못한 학생이면 404다.
  Future<GraduationPlan> getGraduationPlan();

  Future<NextCourses> getNextCourses();

  /// [page]는 0부터다.
  Future<Credit> getCredit(int page);

  Future<Invite> getInvite();

  Future<MissionBoard> getMissions();

  /// [id]가 null이면 받을 수 있는 것을 모두 받는다. 받은 크레딧을 돌려준다.
  Future<int> claimMission(String? id);

  Future<void> openMissionLink(String id);

  Future<void> enterMissionCode(String id, String code);

  Future<Competency> getCompetency();

  Future<void> consentCompetency();

  Future<List<CalendarRow>> getCalendar();
}
