import '../../../auth/domain/entities/profile.dart';
import '../../../notice/domain/entities/notice_category.dart';
import '../../domain/entities/academic.dart';
import '../../domain/entities/competency.dart';
import '../../domain/entities/credit.dart';
import '../../domain/entities/eligible.dart';
import '../../domain/entities/invite.dart';
import '../../domain/entities/mission.dart';
import '../../domain/entities/school_record.dart';

List<T> _list<T>(Object? rows, T Function(Map<String, dynamic> row) map) => [
  for (final row in rows as List<dynamic>) map(row as Map<String, dynamic>),
];

/// 서버의 MyActivityResponse와 RecommendationResponse 목록.
Eligible eligibleFromJson(Map<String, dynamic> activity, List<dynamic> recommendations) {
  final unlocks = activity['unlocks'] as Map<String, dynamic>;
  final categories = {for (final category in NoticeCategory.values) category.name.toUpperCase(): category};
  return Eligible(
    count: activity['eligibleNow'] as int,
    unlocks: {for (final field in ProfileField.values) field: unlocks[field.name] as int},
    notices: _list(recommendations, (row) {
      final notice = row['notice'] as Map<String, dynamic>;
      final applyEnd = notice['applyEnd'] as String?;
      // 줄 하나에 다 담을 수 없어 앞의 조건 세 개만 본다
      final conditions = (row['conditions'] as List<dynamic>).take(3).cast<Map<String, dynamic>>();
      List<String> texts(String result) => [
        for (final condition in conditions)
          if (condition['result'] == result) condition['text'] as String,
      ];
      return (
        id: notice['id'] as String,
        title: notice['title'] as String,
        category: categories[notice['category']] ?? NoticeCategory.general,
        applyEnd: applyEnd == null ? null : DateTime.parse(applyEnd),
        eligible: row['verdict'] == 'ELIGIBLE',
        matched: texts('MATCH'),
        unknown: texts('UNKNOWN'),
      );
    }),
  );
}

/// 서버의 AcademicResponse.
Academic academicFromJson(Map<String, dynamic> json) {
  final result = json['result'] as Map<String, dynamic>?;
  return Academic(consented: json['consented'] as bool, result: result == null ? null : _result(result));
}

/// 서버의 SchoolFinance.
SchoolFinance financeFromJson(Map<String, dynamic> json) => (
  scholarshipTotal: json['scholarshipTotal'] as int,
  semesters: _list(json['semesters'], (row) {
    final payment = row['payment'] as Map<String, dynamic>?;
    return (
      term: _term(row['term']),
      payment: payment == null
          ? null
          : (
              tuition: payment['tuition'] as int,
              deducted: payment['deducted'] as int,
              billed: payment['billed'] as int,
              paid: payment['paid'] as int,
            ),
      scholarships: _list(
        row['scholarships'],
        (scholarship) => (
          name: scholarship['name'] as String,
          source: scholarship['source'] as String,
          method: scholarship['method'] as String,
          amount: scholarship['amount'] as int,
          paidOn: _date(scholarship['paidOn']),
        ),
      ),
    );
  }),
);

/// 서버의 CurrentGrades.
CurrentGrades currentGradesFromJson(Map<String, dynamic> json) => (
  open: json['open'] as bool,
  term: json['term'] == null ? null : _term(json['term']),
  to: _date(json['to']),
  averageGrade: json['averageGrade'] as num?,
  earnedCredits: json['earnedCredits'] as num,
  countedCourses: json['countedCourses'] as int,
  courses: _list(
    json['courses'],
    (row) => (
      name: row['name'] as String,
      category: row['category'] as String,
      credits: row['credits'] as num?,
      state: switch (row['state']) {
        'POSTED' => GradeState.posted,
        'EVALUATION_REQUIRED' => GradeState.evaluationRequired,
        _ => GradeState.notPosted,
      },
      grade: row['grade'] as String?,
      score: row['score'] as num?,
      items: _list(
        row['items'],
        (item) => (name: item['name'] as String, weight: item['weight'] as num, score: item['score'] as num?),
      ),
    ),
  ),
);

DateTime? _date(Object? value) => value == null ? null : DateTime.parse(value as String);

Term _term(Object? json) => (year: (json as Map<String, dynamic>)['year'] as int, name: json['name'] as String);

AcademicResult _result(Map<String, dynamic> json) {
  final summary = json['summary'] as Map<String, dynamic>;
  final graduation = json['graduation'] as Map<String, dynamic>?;
  return AcademicResult(
    averageGrade: summary['averageGrade'] as num?,
    majorAverageGrade: summary['majorAverageGrade'] as num?,
    earnedCredits: summary['earnedCredits'] as num?,
    majorCredits: summary['majorCredits'] as num?,
    generalCredits: summary['generalCredits'] as num?,
    semesters: _list(
      json['semesters'],
      (row) => (
        term: _term(row['term']),
        averageGrade: row['averageGrade'] as num?,
        credits: row['credits'] as num,
        courses: _list(
          row['courses'],
          (course) => (
            name: course['name'] as String,
            category: course['category'] as String,
            credits: course['credits'] as num?,
            grade: course['grade'] as String,
          ),
        ),
      ),
    ),
    currentTerm: _term(json['currentTerm']),
    currentCourses: _list(
      json['currentCourses'],
      (row) => (
        name: row['name'] as String,
        credits: row['credits'] as num?,
        slots: _list(
          row['slots'],
          (slot) => (
            day: slot['day'] as String,
            start: slot['start'] as String,
            end: slot['end'] as String,
            room: slot['room'] as String?,
          ),
        ),
      ),
    ),
    graduation: graduation == null ? null : _graduation(graduation),
    fetchedAt: DateTime.parse(json['fetchedAt'] as String),
  );
}

Graduation _graduation(Map<String, dynamic> json) => (
  credits: _list(
    json['credits'],
    (row) => (
      name: row['name'] as String,
      required: row['required'] as num,
      earned: row['earned'] as num,
      lacking: row['lacking'] as num,
    ),
  ),
  certifications: _list(
    json['certifications'],
    (row) => (name: row['name'] as String, status: row['status'] as String),
  ),
  requiredGroups: _list(
    json['requiredGroups'],
    (row) => (
      category: row['category'] as String,
      requiredCount: row['requiredCount'] as int,
      courses: _list(
        row['courses'],
        (course) => (
          courseNumber: course['courseNumber'] as String,
          name: course['name'] as String,
          state: switch (course['state']) {
            'DONE' => CourseState.done,
            'TAKING' => CourseState.taking,
            _ => CourseState.notTaken,
          },
        ),
      ),
    ),
  ),
);

/// 서버의 GraduationPlanResponse.
GraduationPlan graduationPlanFromJson(Map<String, dynamic> json) => (
  headline: json['headline'] as String,
  steps: _list(json['steps'], (row) => (title: row['title'] as String, reason: row['reason'] as String)),
);

/// 서버의 NextCoursesResponse.
NextCourses nextCoursesFromJson(Map<String, dynamic> json) => (
  term: json['term'] == null ? null : _term(json['term']),
  courses: {
    for (final course in (json['courses'] as List<dynamic>).cast<Map<String, dynamic>>())
      course['courseNumber'] as String: _list(
        course['sections'],
        (section) => (
          section: section['section'] as String,
          department: section['department'] as String,
          schedule: section['schedule'] as String?,
          instructor: section['instructor'] as String?,
        ),
      ),
  },
);

/// 서버의 InviteResponse.
Invite inviteFromJson(Map<String, dynamic> json) => (
  code: json['code'] as String,
  path: json['path'] as String,
  friends: json['friends'] as int,
  received: json['received'] as int,
  inviterAmount: json['inviterAmount'] as int,
  inviteeAmount: json['inviteeAmount'] as int,
);

/// 서버의 CreditResponse.
Credit creditFromJson(Map<String, dynamic> json) {
  final histories = json['histories'] as Map<String, dynamic>;
  return (
    balance: json['balance'] as int,
    paid: json['paid'] as int,
    earned: json['earned'] as int,
    examDebt: json['examDebt'] as int? ?? 0,
    entries: _list(
      histories['content'],
      (row) => (
        id: row['id'] as String,
        label: row['label'] as String,
        amount: row['amount'] as int,
        balance: row['balance'] as int,
        reason: row['reason'] as String?,
        createdAt: DateTime.parse(row['createdAt'] as String),
      ),
    ),
    totalPages: (histories['page'] as Map<String, dynamic>)['totalPages'] as int,
  );
}

/// 서버의 CompetencyResponse.
Competency competencyFromJson(Map<String, dynamic> json) {
  final result = json['result'] as Map<String, dynamic>?;
  if (result == null) return Competency(consented: json['consented'] as bool);
  final ranking = result['ranking'] as Map<String, dynamic>?;
  return Competency(
    consented: json['consented'] as bool,
    result: (
      total: result['total'] as num,
      scores: _list(result['scores'], (row) => (name: row['name'] as String, mine: row['mine'] as num)),
      ranking: ranking == null
          ? null
          : (
              topPercent: ranking['topPercent'] as int,
              memberCount: ranking['memberCount'] as int,
              gapToNext: ranking['gapToNext'] as int?,
            ),
      averages: _list(
        result['averages'],
        (row) => (
          base: AverageBase.values.byName((row['base'] as String).toLowerCase()),
          memberCount: row['memberCount'] as int,
          values: (row['values'] as Map<String, dynamic>).cast<String, num>(),
        ),
      ),
    ),
  );
}

MissionBoard missionBoardFromJson(Map<String, dynamic> json) {
  final streak = json['streak'] as Map<String, dynamic>;
  return (
    claimable: json['claimable'] as int,
    streakDays: streak['days'] as int,
    cycleDay: streak['cycleDay'] as int,
    milestones: _list(
      streak['milestones'],
      (row) => (day: row['day'] as int, amount: row['amount'] as int, state: _missionState(row['state'] as String)),
    ),
    daily: _list(json['daily'], _mission),
    once: _list(json['once'], _mission),
    events: _list(json['events'], _mission),
  );
}

Mission _mission(Map<String, dynamic> row) => (
  id: row['id'] as String,
  title: row['title'] as String,
  description: row['description'] as String,
  amount: row['amount'] as int,
  state: _missionState(row['state'] as String),
);

MissionState _missionState(String state) => switch (state) {
  'READY' => MissionState.ready,
  'CLAIMED' => MissionState.claimed,
  'ENDED' => MissionState.ended,
  'SOLD_OUT' => MissionState.soldOut,
  _ => MissionState.todo,
};
