import '../../notice/presentation/notice_labels.dart';
import '../domain/entities/quiz.dart';

const quizzesPath = '/quizzes';
const quizResultsPath = '$quizzesPath/results';

String quizPath(String id) => '$quizzesPath/$id';
String quizOpenPath(String id) => '${quizPath(id)}/open';
String quizRoomPath(String id) => '$quizzesPath/rooms/$id';
String quizResultPath(String roomId, int round) => '$quizResultsPath/$roomId/$round';

/// "어제", "오늘", "12월 28일".
String quizDay(DateTime at) => daysLeft(seoulTime(at)) == -1 ? '어제' : dayText(at);

/// "어제 고쳤어요", "12월 29일에 고쳤어요".
String didOn(DateTime at, String did) {
  final day = quizDay(at);
  return '$day${day.endsWith('일') && day.contains('월') ? '에' : ''} $did';
}

/// "3문제 · 어제 고쳤어요", "3문제 · 12월 29일에 방을 열었어요".
String aboutQuiz(QuizSummary quiz) =>
    '${quiz.questionCount}문제 · ${switch (quiz.lastOpenedAt) {
      final at? => didOn(at, '방을 열었어요'),
      null => didOn(quiz.updatedAt, '고쳤어요'),
    }}';

String quizTitleOf(String title) => title.isEmpty ? '제목 없는 퀴즈' : title;

String hiddenQuizText(String reason) => '신고로 숨겨진 퀴즈예요. 내용을 고치면 확인한 뒤 다시 쓸 수 있어요. 까닭: $reason';

/// 띄어쓰기와 대소문자를 빼고 견준다.
String plainAnswer(String text) => text.replaceAll(RegExp(r'\s'), '').toLowerCase();

/// 답을 글로. 객관식이면 "2번 이진 탐색".
String sayAnswer(QuizReveal question, String answer) =>
    question.kind == QuizKind.choice ? '$answer번 ${question.choices[int.parse(answer) - 1]}' : answer;

String sayAnswers(QuizReveal question) => question.answers.map((it) => sayAnswer(question, it)).join(', ');

String secondsText(int millis) => '${(millis / 1000).toStringAsFixed(1)}초';

int secondsLeft(Duration left) => (left.inMilliseconds / 1000).ceil();

/// 남은 시간: "2:41".
String waitText(Duration left) {
  final seconds = secondsLeft(left);
  return '${seconds ~/ 60}:${'${seconds % 60}'.padLeft(2, '0')}';
}

String nameRule({required bool isNicknameAllowed}) => isNicknameAllowed ? '별명으로도 함께할 수 있어요' : '실명으로 함께해요';

/// 중간에 마친 까닭. 끝까지 풀었으면 비어 있다.
String stoppedText(QuizFinish? finish) => switch (finish) {
  QuizFinish.hostLost => '방장이 돌아오지 않아 퀴즈를 마쳤어요',
  QuizFinish.hostEnded => '방장이 퀴즈를 마쳤어요',
  _ => '',
};

/// "3문제", 중간에 마쳤으면 "10문제 중 4문제까지".
String upTo(int completedCount, int questionCount) =>
    completedCount < questionCount ? '$questionCount문제 중 $completedCount문제까지' : '$questionCount문제';

// 웹(web/components/Icon.tsx)과 같은 선이다
const doorPath = 'M6.5 20V5a1 1 0 0 1 1-1h9a1 1 0 0 1 1 1v15M4 20h16M14 12v.1';
const clockPath = 'M12 4a8 8 0 1 0 0 16a8 8 0 1 0 0-16M12 7.5V12l3 2';
const photoPath =
    'M5 5h14a1 1 0 0 1 1 1v12a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1V6a1 1 0 0 1 1-1ZM4.5 16l4.5-4.5 3.5 3.5 2.5-2.5 4.5 4.5M15.5 9v.1';
const checkPath = 'M5 12.5l4.5 4.5L19 7.5';
const downPath = 'm6 9 6 6 6-6';
