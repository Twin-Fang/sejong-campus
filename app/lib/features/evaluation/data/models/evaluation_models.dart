import '../../domain/entities/evaluation.dart';

List<Map<String, dynamic>> _rows(Map<String, dynamic> json, String key) =>
    (json[key] as List<dynamic>).cast<Map<String, dynamic>>();

EvaluationTerm evaluationTermFromJson(Map<String, dynamic> json) => EvaluationTerm(
  open: json['open'] as bool,
  to: json['to'] == null ? null : DateTime.parse(json['to'] as String),
  courses: [
    for (final row in _rows(json, 'courses'))
      EvaluationCourse(
        courseNumber: row['courseNumber'] as String,
        section: row['section'] as String,
        name: row['name'] as String,
        surveys: [
          for (final it in _rows(row, 'surveys')) (instructor: it['instructor'] as String, done: it['done'] as bool),
        ],
        opinion: OpinionState.values.byName((row['opinion'] as String).toLowerCase()),
      ),
  ],
);

EvaluationForm evaluationFormFromJson(Map<String, dynamic> json) => EvaluationForm(
  reviewed: json['reviewed'] as bool,
  surveys: [
    for (final survey in _rows(json, 'surveys'))
      SurveyForm(
        instructor: survey['instructor'] as String,
        written: (survey['written'] as List<dynamic>).cast<String>(),
        questions: [
          for (final it in _rows(survey, 'questions'))
            SurveyQuestion(
              number: it['number'] as int,
              text: it['text'] as String,
              options: [
                for (final option in _rows(it, 'options'))
                  (value: option['value'] as String, label: option['label'] as String),
              ],
            ),
        ],
      ),
  ],
);

EvaluationDraft evaluationDraftFromJson(Map<String, dynamic> json) => EvaluationDraft(
  good: json['good'] as String,
  improve: json['improve'] as String,
  answers: {
    for (final survey in _rows(json, 'surveys'))
      survey['instructor'] as String: {
        for (final it in _rows(survey, 'answers')) it['number'] as int: it['value'] as String,
      },
  },
);

Map<String, dynamic> surveyInputToJson(SurveyInput input) => {
  'instructor': input.instructor,
  'answers': [
    for (final MapEntry(:key, :value) in input.answers.entries) {'number': key, 'value': value},
  ],
  'written': input.written,
};

Map<String, dynamic> opinionInputToJson(OpinionInput input) => {
  'good': input.good,
  'improve': input.improve,
  'extra': input.extra,
  'secret': input.secret,
  'anonymous': input.anonymous,
};
