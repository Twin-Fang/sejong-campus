import '../../domain/entities/quiz.dart';

QuizKind _kind(Object? code) => QuizKind.values.firstWhere((it) => it.code == code);

DateTime _time(Object? text) => DateTime.parse(text! as String);

DateTime? _timeOrNull(Object? text) => text == null ? null : _time(text);

List<Map<String, dynamic>> _rows(Object? json) => (json as List? ?? const []).cast<Map<String, dynamic>>();

List<String> _texts(Object? json) => [...(json as List? ?? const []).cast<String>()];

// 서버의 값: HOST_LOST → hostLost
QuizFinish? _finish(Object? code) => switch (code) {
  'COMPLETED' => QuizFinish.completed,
  'HOST_ENDED' => QuizFinish.hostEnded,
  'HOST_LOST' => QuizFinish.hostLost,
  _ => null,
};

QuizSummary quizSummaryFromJson(Map<String, dynamic> json) => (
  id: json['id'] as String,
  title: json['title'] as String,
  isCompleted: json['completed'] as bool,
  questionCount: json['questionCount'] as int,
  hiddenReason: json['hiddenReason'] as String?,
  lastOpenedAt: _timeOrNull(json['lastOpenedAt']),
  updatedAt: _time(json['updatedAt']),
);

Quiz quizFromJson(Map<String, dynamic> json) => (
  id: json['id'] as String,
  draft: (
    title: json['title'] as String,
    questions: [
      for (final row in _rows(json['questions']))
        QuizQuestion(
          kind: _kind(row['kind']),
          text: row['text'] as String? ?? '',
          choices: _texts(row['choices']),
          answers: _texts(row['answers']),
          seconds: row['seconds'] as int,
          imageId: row['imageId'] as String?,
          explanation: row['explanation'] as String? ?? '',
        ),
    ],
  ),
  isCompleted: json['completed'] as bool,
  missing: [
    for (final row in _rows(json['missing'])) (number: row['number'] as int?, message: row['message'] as String),
  ],
  hiddenReason: json['hiddenReason'] as String?,
  updatedAt: json['updatedAt'] as String,
);

Map<String, dynamic> quizToJson(QuizDraft draft) => {
  'title': draft.title,
  'questions': [
    for (final question in draft.questions)
      {
        'kind': question.kind.code,
        'text': question.text,
        // 다른 종류로 바꿔도 적던 보기를 화면에 남겨 두어서, 보낼 때 뺀다
        'choices': question.kind == QuizKind.choice ? question.choices : const <String>[],
        'answers': question.answers,
        'seconds': question.seconds,
        'imageId': question.imageId,
        'explanation': question.explanation,
      },
  ],
};

HostingRoom hostingRoomFromJson(Map<String, dynamic> json) => (
  id: json['id'] as String,
  name: json['name'] as String,
  isConnected: json['hostConnected'] as bool,
  deadline: _time(json['hostDeadline']),
  now: _time(json['now']),
);

QuizRoom quizRoomFromJson(Map<String, dynamic> json) => QuizRoom(
  id: json['id'] as String,
  code: json['code'] as String? ?? '',
  name: json['name'] as String? ?? '',
  quizTitle: json['quizTitle'] as String? ?? '',
  questionCount: json['questionCount'] as int,
  isNicknameAllowed: json['nicknameAllowed'] as bool,
  hostPlays: json['hostPlays'] as bool,
  version: json['version'] as int,
  phase: QuizPhase.values.byName((json['phase'] as String).toLowerCase()),
  closeReason: json['closeReason'] as String?,
  isHost: json['host'] as bool,
  isJoined: json['joined'] as bool,
  round: json['round'] as int,
  playerCount: json['playerCount'] as int,
  answeredCount: json['answeredCount'] as int,
  hostDeadline: _timeOrNull(json['hostDeadline']),
  players: [
    for (final row in _rows(json['players']))
      (
        name: row['name'] as String,
        detail: row['nameDetail'] as String?,
        isHost: row['host'] as bool,
        isMe: row['mine'] as bool,
      ),
  ],
  question: switch (json['question']) {
    final Map<String, dynamic> row => (
      number: row['number'] as int,
      kind: _kind(row['kind']),
      seconds: row['seconds'] as int,
      startsAt: _time(row['startsAt']),
      endsAt: _time(row['endsAt']),
      text: row['text'] as String? ?? '',
      choices: _texts(row['choices']),
      imagePath: row['imageUrl'] as String?,
      myAnswer: row['myAnswer'] as String?,
    ),
    _ => null,
  },
  reveal: switch (json['reveal']) {
    final Map<String, dynamic> row => _revealFromJson(row),
    _ => null,
  },
  ranking: _ranking(json['ranking']),
  finish: _finish(json['finishReason']),
  completedCount: json['completedCount'] as int,
  results: [for (final row in _rows(json['results'])) _revealFromJson(row)],
  now: _time(json['now']),
);

QuizReveal _revealFromJson(Map<String, dynamic> json) => (
  number: json['number'] as int,
  kind: _kind(json['kind']),
  text: json['text'] as String,
  choices: _texts(json['choices']),
  imagePath: json['imageUrl'] as String?,
  answers: _texts(json['answers']),
  explanation: json['explanation'] as String? ?? '',
  counts: switch (json['counts']) {
    final Map<String, dynamic> row => (
      players: row['players'] as int,
      correct: row['correct'] as int,
      wrong: row['wrong'] as int,
      unanswered: row['unanswered'] as int,
      choices: (row['choices'] as Map<String, dynamic>? ?? const {}).cast<String, int>(),
    ),
    _ => null,
  },
  myAnswer: json['myAnswer'] as String?,
  isMyAnswerRight: json['myCorrect'] as bool?,
  myMillis: json['myMillis'] as int?,
);

List<QuizRank> _ranking(Object? json) => [
  for (final row in _rows(json))
    (
      rank: row['rank'] as int,
      change: row['rankChange'] as int,
      name: row['name'] as String,
      detail: row['nameDetail'] as String?,
      isMe: row['mine'] as bool,
      correctCount: row['correctCount'] as int,
      millis: row['timeMillis'] as int,
    ),
];

QuizPulse quizPulseFromJson(Map<String, dynamic> json) => (
  version: json['version'] as int,
  playerCount: json['playerCount'] as int,
  answeredCount: json['answeredCount'] as int,
  hostDeadline: _timeOrNull(json['hostDeadline']),
  now: _time(json['now']),
);

QuizPast quizPastFromJson(Map<String, dynamic> json) => (
  roomId: json['roomId'] as String,
  round: json['round'] as int,
  roomName: json['roomName'] as String,
  isHost: json['host'] as bool,
  finishedAt: _time(json['finishedAt']),
  completedCount: json['completedCount'] as int,
  questionCount: json['questionCount'] as int,
  playerCount: json['playerCount'] as int,
  myRank: json['myRank'] as int?,
  myCorrectCount: json['myCorrectCount'] as int?,
);

QuizResult quizResultFromJson(Map<String, dynamic> json) => (
  roomName: json['roomName'] as String,
  isHost: json['host'] as bool,
  finishedAt: _time(json['finishedAt']),
  finish: _finish(json['finishReason']),
  completedCount: json['completedCount'] as int,
  questionCount: json['questionCount'] as int,
  playerCount: json['playerCount'] as int,
  ranking: _ranking(json['ranking']),
  questions: [for (final row in _rows(json['questions'])) _revealFromJson(row)],
);

/// 채팅 메시지에 담긴 퀴즈(ChatQuizResponse).
SharedQuiz? sharedQuizFromJson(Object? json) => switch (json) {
  final Map<String, dynamic> it => (
    roomId: it['roomId'] as String,
    name: it['name'] as String,
    questionCount: it['questionCount'] as int,
    isNicknameAllowed: it['nicknameAllowed'] as bool,
    round: it['round'] as int?,
    title: it['title'] as String? ?? '',
    detail: it['detail'] as String? ?? '',
  ),
  _ => null,
};
