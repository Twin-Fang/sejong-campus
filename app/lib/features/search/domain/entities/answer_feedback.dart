/// 답변이 도움이 됐는지. 이름은 웹과 같고 서버에는 대문자로 보낸다.
enum AnswerRating { like, dislike }

/// 답변이 아쉬운 이유. 이름은 웹과 같고 서버에는 대문자로 보낸다.
enum AnswerFeedbackReason {
  wrong('틀렸어요'),
  incomplete('부족해요'),
  outdated('오래됐어요'),
  other('다른 이유예요');

  const AnswerFeedbackReason(this.label);

  final String label;
}

/// 답변에 남긴 평가. 평가하지 않았으면 [rating]이 null이다.
class AnswerFeedback {
  const AnswerFeedback({this.rating, this.reason});

  final AnswerRating? rating;

  /// 싫어요에만 있고, 고르지 않았으면 null이다.
  final AnswerFeedbackReason? reason;
}

/// 두 답 가운데 고른 것. [current]는 원래 답, [candidate]는 함께 온 두 번째 답이다. 서버에는 대문자로 보낸다.
enum AnswerVersion { current, candidate }
