import 'dart:math';

/// 서버의 QuizKind.
enum QuizKind {
  ox('O/X'),
  choice('객관식'),
  short('단답형');

  const QuizKind(this.label);

  final String label;

  /// 서버의 값.
  String get code => name.toUpperCase();
}

const quizSeconds = [10, 20, 30, 45, 60];
// 서버의 QuizRequest, QuizQuestion, QuizRoomSettings와 같다
const quizTitleLength = 40;
const quizTextLength = 200;
const quizChoiceLength = 60;
const quizAnswerLength = 30;
const quizExplanationLength = 300;
const quizRoomNameLength = 30;
const quizNicknameLength = 10;
const quizMinChoices = 2;
const quizMaxChoices = 4;
const quizMaxAnswers = 10;
const quizMaxQuestions = 50;

/// 만드는 문제 하나. [answers]는 O/X면 "O"나 "X" 하나, 객관식이면 1부터 세는 보기의 번호 하나, 단답형이면 인정할 답 모두다.
class QuizQuestion {
  const QuizQuestion({
    this.kind = QuizKind.choice,
    this.text = '',
    this.choices = const ['', '', '', ''],
    this.answers = const [],
    this.seconds = 20,
    this.imageId,
    this.explanation = '',
  });

  final QuizKind kind;
  final String text;
  final List<String> choices;
  final List<String> answers;
  final int seconds;
  final String? imageId;
  final String explanation;

  QuizQuestion change({
    String? text,
    List<String>? choices,
    List<String>? answers,
    int? seconds,
    String? Function()? imageId,
    String? explanation,
  }) => QuizQuestion(
    kind: kind,
    text: text ?? this.text,
    choices: choices ?? this.choices,
    answers: answers ?? this.answers,
    seconds: seconds ?? this.seconds,
    imageId: imageId == null ? this.imageId : imageId(),
    explanation: explanation ?? this.explanation,
  );

  /// 종류를 바꾼다. 정답은 비우고, 적던 보기는 다시 객관식으로 돌아올 때 쓰게 남긴다.
  QuizQuestion turnInto(QuizKind kind) => QuizQuestion(
    kind: kind,
    text: text,
    choices: choices.isEmpty ? const ['', '', '', ''] : choices,
    seconds: seconds,
    imageId: imageId,
    explanation: explanation,
  );

  /// 보기 하나를 지운다. 정답의 번호도 맞춘다.
  QuizQuestion removeChoice(int at) {
    final right = answers.isEmpty ? null : int.parse(answers.first) - 1;
    return change(
      choices: [...choices]..removeAt(at),
      answers: right == null || right == at ? const [] : ['${right > at ? right : right + 1}'],
    );
  }
}

typedef QuizDraft = ({String title, List<QuizQuestion> questions});

/// 내 퀴즈 목록의 한 줄. [hiddenReason]은 관리자가 숨긴 까닭이다.
typedef QuizSummary = ({
  String id,
  String title,
  bool isCompleted,
  int questionCount,
  String? hiddenReason,
  DateTime? lastOpenedAt,
  DateTime updatedAt,
});

/// 완성하기 전에 채울 것. [number]가 null이면 퀴즈 전체에 관한 것이다.
typedef QuizMissing = ({int? number, String message});

/// [updatedAt]은 저장할 때 서버에 그대로 돌려보내는 값이라 글로 둔다.
typedef Quiz = ({
  String id,
  QuizDraft draft,
  bool isCompleted,
  List<QuizMissing> missing,
  String? hiddenReason,
  String updatedAt,
});

/// [nickname]은 이름을 고르는 방에서 방장도 풀 때만 적는다.
typedef QuizRoomSettings = ({String name, bool isNicknameAllowed, bool hostPlays, String? nickname});

/// 내가 방장이고 아직 끝나지 않은 방. [deadline]까지 돌아가지 않으면 끝난다.
typedef HostingRoom = ({String id, String name, bool isConnected, DateTime deadline, DateTime now});

/// 서버의 QuizPhase. [ready]는 문제가 나오기 전의 3초다.
enum QuizPhase { lobby, ready, question, reveal, finished, closed }

/// 서버의 QuizFinishReason. [hostLost]는 방장이 3분 동안 돌아오지 않은 것이다.
enum QuizFinish { completed, hostEnded, hostLost }

/// 방에 있는 사람. [detail]은 실명이 같은 사람이 있을 때 붙이는 학과와 학번이다.
typedef QuizPlayer = ({String name, String? detail, bool isHost, bool isMe});

/// 지금 문제. 나오기 전에는 [text]가 비어 있다. [myAnswer]는 이미 낸 답이다.
typedef QuizRoomQuestion = ({
  int number,
  QuizKind kind,
  int seconds,
  DateTime startsAt,
  DateTime endsAt,
  String text,
  List<String> choices,
  String? imagePath,
  String? myAnswer,
});

/// [players]는 내지 않은 사람을 포함한 전체다. 단답형이면 [choices]가 비어 있다.
typedef QuizCounts = ({int players, int correct, int wrong, int unanswered, Map<String, int> choices});

/// 끝난 문제. [counts]는 정답을 보일 때는 모두에게, 그 뒤에는 방장에게만 온다.
typedef QuizReveal = ({
  int number,
  QuizKind kind,
  String text,
  List<String> choices,
  String? imagePath,
  List<String> answers,
  String explanation,
  QuizCounts? counts,
  String? myAnswer,
  bool? isMyAnswerRight,
  int? myMillis,
});

/// [change]는 앞 문제에서 오르면 양수다.
typedef QuizRank = ({int rank, int change, String name, String? detail, bool isMe, int correctCount, int millis});

/// 함께 푸는 방. 정답은 문제가 끝난 뒤의 [reveal]과 [results]에만 온다.
class QuizRoom {
  const QuizRoom({
    required this.id,
    required this.code,
    required this.name,
    required this.quizTitle,
    required this.questionCount,
    required this.isNicknameAllowed,
    required this.hostPlays,
    required this.version,
    required this.phase,
    required this.closeReason,
    required this.isHost,
    required this.isJoined,
    required this.round,
    required this.playerCount,
    required this.answeredCount,
    required this.hostDeadline,
    required this.players,
    required this.question,
    required this.reveal,
    required this.ranking,
    required this.finish,
    required this.completedCount,
    required this.results,
    required this.now,
  });

  final String id;
  final String code;
  final String name;
  final String quizTitle;
  final int questionCount;
  final bool isNicknameAllowed;
  final bool hostPlays;
  final int version;
  final QuizPhase phase;

  /// 관리자가 닫은 까닭. 방장에게만 온다.
  final String? closeReason;
  final bool isHost;
  final bool isJoined;
  final int round;
  final int playerCount;
  final int answeredCount;

  /// 방장이 끊겼을 때만 있고, 이때까지 돌아오지 않으면 퀴즈를 마친다.
  final DateTime? hostDeadline;

  /// 대기실에서만 온다.
  final List<QuizPlayer> players;
  final QuizRoomQuestion? question;
  final QuizReveal? reveal;
  final List<QuizRank> ranking;
  final QuizFinish? finish;
  final int completedCount;
  final List<QuizReveal> results;

  /// 서버의 시각.
  final DateTime now;

  /// 문제를 풀고 있는 동안.
  bool get isPlaying => const {QuizPhase.ready, QuizPhase.question, QuizPhase.reveal}.contains(phase);

  int get myIndex => ranking.indexWhere((it) => it.isMe);
  QuizRank? get mine => myIndex < 0 ? null : ranking[myIndex];

  /// 정답 화면에서 보일 내 앞뒤의 순위.
  List<QuizRank> nearMe(int count) {
    final from = max(0, min(myIndex - 1, ranking.length - count));
    return [...ranking.skip(from).take(count)];
  }
}

typedef QuizPulse = ({int version, int playerCount, int answeredCount, DateTime? hostDeadline, DateTime now});

/// 지난 결과 목록의 한 줄. [isHost]면 내가 연 것이고, [myRank]가 있으면 내가 푼 것이다. 함께 푼 방장은 둘 다다.
typedef QuizPast = ({
  String roomId,
  int round,
  String roomName,
  bool isHost,
  DateTime finishedAt,
  int completedCount,
  int questionCount,
  int playerCount,
  int? myRank,
  int? myCorrectCount,
});

typedef QuizResult = ({
  String roomName,
  bool isHost,
  DateTime finishedAt,
  QuizFinish? finish,
  int completedCount,
  int questionCount,
  int playerCount,
  List<QuizRank> ranking,
  List<QuizReveal> questions,
});

/// 채팅방에 보낸 퀴즈. [round]가 null이면 방을, 아니면 그 차례의 결과를 보낸 것이다.
typedef SharedQuiz = ({
  String roomId,
  String name,
  int questionCount,
  bool isNicknameAllowed,
  int? round,
  String title,
  String detail,
});
