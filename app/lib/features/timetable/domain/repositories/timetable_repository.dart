import '../entities/timetable.dart';

/// 시간표를 읽고 저장하는 약속. 실패하면 모두 AppException을 던진다.
abstract interface class TimetableRepository {
  Future<Timetables> getTimetables();

  /// [query]가 비어 있으면 내 학과의 강의가 온다.
  Future<LectureSearchResult> searchLectures(Term term, String query);

  /// [id]가 null이면 새로 만든다. 고칠 때는 이름과 강의를 통째로 바꾼다.
  Future<Timetable> save(String? id, {required Term term, required String name, required List<String> lectureKeys});

  Future<void> delete(String id);
}
