import '../../chat/presentation/chat_labels.dart';
import '../domain/entities/study_timer.dart';

const studyTimerPath = '/study-timer';
const studyRankingPath = '$studyTimerPath/ranking';
const studyRecordsPath = '$studyTimerPath/records';

/// "2시간 57분", "3시간", "0분". 초는 버린다.
String studyTime(int seconds) {
  final minutes = seconds ~/ 60, hours = minutes ~/ 60, rest = minutes % 60;
  return [if (hours > 0) '$hours시간', if (rest > 0 || hours == 0) '$rest분'].join(' ');
}

/// "0:42:18".
String studyClock(int seconds) {
  String two(int value) => '$value'.padLeft(2, '0');
  return '${seconds ~/ 3600}:${two(seconds ~/ 60 % 60)}:${two(seconds % 60)}';
}

/// "오후 2:10 ~ 오후 3:34". 도는 중이면 "오후 2:10 ~ 지금".
String studySpan(DateTime start, DateTime? end) =>
    '${chatClockText(start)} ~ ${end == null ? '지금' : chatClockText(end)}';

extension StudyGroupWords on StudyGroupBy {
  /// "학과를", "학년을".
  String get asObject => this == StudyGroupBy.major ? '학과를' : '학년을';

  /// "학과는", "학년은".
  String get asTopic => this == StudyGroupBy.major ? '학과는' : '학년은';
}

/// 순위 화면에서 고르는 순위. 앞의 넷은 학생 순위이고 뒤의 둘은 묶음끼리 견준다.
enum StudyBoard {
  friend(scope: StudyScope.friend),
  major(scope: StudyScope.major),
  grade(scope: StudyScope.grade),
  all(scope: StudyScope.all),
  majors(by: StudyGroupBy.major),
  grades(by: StudyGroupBy.grade);

  const StudyBoard({this.scope, this.by});

  final StudyScope? scope;
  final StudyGroupBy? by;

  /// 화면과 고르는 판에 쓰는 이름. 내 학과나 학년을 모르면 그 순위는 null이고 판에서 뺀다.
  String? nameFor(StudyRanking mine) => switch (this) {
    friend => '친구',
    major => mine.myMajor,
    grade => mine.myGrade,
    all => '전체',
    majors || grades => '${by!.label}끼리',
  };
}
