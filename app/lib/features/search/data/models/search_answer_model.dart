import '../../../notice/domain/entities/notice_category.dart';
import '../../domain/entities/answer_feedback.dart';
import '../../domain/entities/past_question.dart';
import '../../domain/entities/search_answer.dart';

/// 서버의 SearchResponse.
SearchAnswer searchAnswerFromJson(Map<String, dynamic> json) => SearchAnswer(
  status: switch (json['status']) {
    'ANSWERED' => AnswerStatus.answered,
    'NOT_FOUND' => AnswerStatus.notFound,
    'LIST_ONLY' => AnswerStatus.listOnly,
    final status => throw FormatException('모르는 답 상태: $status'),
  },
  listReason: json['listReason'] == 'BUDGET' ? ListReason.budget : ListReason.dailyLimit,
  sentences: [
    for (final row in _rows(json['sentences']))
      AnswerSentence(text: row['text'] as String, sources: (row['sources'] as List<dynamic>).cast<String>()),
  ],
  nextAction: json['nextAction'] as String? ?? '',
  sources: [for (final row in _rows(json['sources'])) _sourceFromJson(row)],
  steps: [
    for (final row in _rows(json['steps'])) SearchStep(label: row['label'] as String, count: row['count'] as int),
  ],
  searched: (json['searched'] as List<dynamic>).cast<String>(),
  historyId: json['historyId'] as String?,
  alternative: switch (json['alternative']) {
    final Map<String, dynamic> alternative => searchAnswerFromJson(alternative),
    _ => null,
  },
);

/// 서버의 QuestionHistoryResponse.
PastQuestion pastQuestionFromJson(Map<String, dynamic> json) => PastQuestion(
  id: json['id'] as String,
  question: json['question'] as String,
  answer: searchAnswerFromJson(json['response'] as Map<String, dynamic>),
  askedAt: DateTime.parse(json['askedAt'] as String),
  reported: json['reported'] as bool? ?? false,
  feedback: AnswerFeedback(
    rating: AnswerRating.values.asNameMap()[(json['rating'] as String?)?.toLowerCase()],
    reason: AnswerFeedbackReason.values.asNameMap()[(json['feedbackReason'] as String?)?.toLowerCase()],
  ),
);

Iterable<Map<String, dynamic>> _rows(Object? list) => (list as List<dynamic>).cast<Map<String, dynamic>>();

SearchSource _sourceFromJson(Map<String, dynamic> json) => SearchSource(
  sid: json['sid'] as String,
  title: json['title'] as String,
  url: json['url'] as String,
  expired: json['status'] == 'EXPIRED',
  documentId: json['documentId'] as String?,
  category: NoticeCategory.values.asNameMap()[(json['category'] as String?)?.toLowerCase()],
  description: json['description'] as String?,
);
