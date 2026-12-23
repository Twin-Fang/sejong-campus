import 'search_answer.dart';

/// 지난 질문과 답.
class PastQuestion {
  const PastQuestion({required this.question, required this.answer, required this.askedAt});

  final String question;
  final SearchAnswer answer;
  final DateTime askedAt;
}
