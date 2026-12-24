/// 강의의견을 냈는지. unknown은 학교에서 상태를 읽지 못한 것이라 등록하지 않는다. 이름은 서버 값의 소문자다.
enum OpinionState { done, left, unknown }

/// 이번 학기 과목 하나에 남은 일. 강의평가 대상이 아니면 [surveys]가 비어 있다.
class EvaluationCourse {
  const EvaluationCourse({
    required this.courseNumber,
    required this.section,
    required this.name,
    required this.surveys,
    required this.opinion,
  });

  final String courseNumber;
  final String section;
  final String name;
  final List<({String instructor, bool done})> surveys;
  final OpinionState opinion;

  String get key => '$courseNumber-$section';
  bool get hasSurveyLeft => surveys.any((it) => !it.done);
  bool get hasOpinionLeft => opinion == OpinionState.left;
  bool get hasLeft => hasSurveyLeft || hasOpinionLeft;
}

/// 학교가 연 강의평가 기간. 기간이 아니면 [open]이 거짓이고 [courses]가 비어 있다.
class EvaluationTerm {
  const EvaluationTerm({required this.open, required this.to, required this.courses});

  final bool open;
  final DateTime? to;
  final List<EvaluationCourse> courses;
}

class SurveyQuestion {
  const SurveyQuestion({required this.number, required this.text, required this.options});

  final int number;
  final String text;
  final List<({String value, String label})> options;
}

/// 학교가 준 문항. [written]은 글로 답하는 문항이다.
class SurveyForm {
  const SurveyForm({required this.instructor, required this.questions, required this.written});

  final String instructor;
  final List<SurveyQuestion> questions;
  final List<String> written;
}

/// [reviewed]면 내 강의평으로 초안을 만들 수 있다.
class EvaluationForm {
  const EvaluationForm({required this.surveys, required this.reviewed});

  final List<SurveyForm> surveys;
  final bool reviewed;
}

/// 강의평으로 만든 초안. [answers]는 교수마다 문항 번호로 고른 값이고, 근거가 없으면 비어 있다.
class EvaluationDraft {
  const EvaluationDraft({required this.answers, required this.good, required this.improve});

  final Map<String, Map<int, String>> answers;
  final String good;
  final String improve;
}

class SurveyInput {
  const SurveyInput({required this.instructor, required this.answers, required this.written});

  final String instructor;
  final Map<int, String> answers;
  final List<String> written;
}

class OpinionInput {
  const OpinionInput({
    required this.good,
    required this.improve,
    required this.extra,
    required this.secret,
    required this.anonymous,
  });

  static const minLength = 20;

  final String good;
  final String improve;
  final String extra;
  final bool secret;
  final bool anonymous;

  /// 학교는 빈칸, .., !!를 빼고 글자를 센다.
  static int lengthOf(String text) => text.replaceAll(RegExp(r'!!|\.\.|\s'), '').length;
}

/// 학생이 확인한 과목 하나의 답.
class EvaluationInput {
  const EvaluationInput({required this.surveys, required this.opinion});

  final List<SurveyInput> surveys;
  final OpinionInput? opinion;
}
