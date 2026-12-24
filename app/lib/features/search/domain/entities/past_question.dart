import 'answer_feedback.dart';
import 'search_answer.dart';

/// 지난 질문과 답.
class PastQuestion {
  const PastQuestion({
    required this.id,
    required this.question,
    required this.answer,
    required this.askedAt,
    required this.reported,
    required this.feedback,
  });

  final String id;
  final String question;
  final SearchAnswer answer;
  final DateTime askedAt;

  /// 이미 신고한 답인지.
  final bool reported;
  final AnswerFeedback feedback;
}
