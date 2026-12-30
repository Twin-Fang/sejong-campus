import '../entities/timetable.dart';
import '../entities/wizard.dart';

/// 시간표를 읽고 저장하는 약속. 실패하면 모두 AppException을 던진다.
abstract interface class TimetableRepository {
  Future<Timetables> getTimetables();

  /// [query]가 비어 있으면 내 학과의 강의가 온다.
  Future<LectureSearchResult> searchLectures(Term term, String query);

  /// [id]가 null이면 새로 만든다. 고칠 때는 이름과 강의를 통째로 바꾼다.
  Future<Timetable> save(String? id, {required Term term, required String name, required List<String> lectureKeys});

  /// 학교의 수강 내역에서 들은 정규 학기를 모두 가져온다. 이미 가져온 학기는 건너뛴다.
  /// 까닭이 SCHOOL_LOGIN_REQUIRED면 학교 접속을 이은 뒤 다시 부른다.
  Future<Timetables> importTaken();

  /// 그 학기의 대표 시간표로 바꾼다.
  Future<void> setMain(String id);

  Future<void> delete(String id);

  /// 마법사가 미리 고른 필수과목과 추천 과목.
  Future<WizardStart> startWizard(Term term);

  /// 글을 조건으로 바꾼다. 무료 질문이 남아 있어도 크레딧을 쓴다.
  /// [price]는 화면에서 안내한 가격이다. 그사이 바뀌었으면 CREDIT_PRICE_CHANGED다.
  Future<WizardWish> readWish(Term term, String text, WizardCondition condition, int price);

  /// [required]는 모두 넣고 [optional]은 학점이 남을 때만 넣는다. 둘 다 학수번호다.
  Future<WizardPlans> plan(
    Term term, {
    required List<String> required,
    required List<String> optional,
    required WizardCondition condition,
  });
}
