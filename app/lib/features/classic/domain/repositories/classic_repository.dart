import '../entities/classic.dart';

/// 고전독서 인증 현황과 검증시험 예약. 실패하면 AppException을 던진다. 까닭이 SCHOOL_LOGIN_REQUIRED면 학교 접속을 이은 뒤 다시 부른다.
abstract interface class ClassicRepository {
  Future<ClassicProgress> getProgress();

  Future<List<ClassicBook>> getBooks();

  Future<List<ClassicExam>> getExams();

  /// 학교에 진짜 예약을 넣는다. 됐는지 모를 때 다시 부르지 않는다.
  Future<ClassicReservation> reserve(ClassicBook book, ClassicExam exam);

  Future<void> cancel(String reservationId);
}
