import '../../../notice/domain/entities/notice_category.dart';

enum AnswerStatus { answered, notFound, listOnly }

/// 답 없이 공지 목록만 주는 까닭.
enum ListReason { dailyLimit, budget }

/// 질문 하나의 답.
class SearchAnswer {
  const SearchAnswer({
    required this.status,
    required this.listReason,
    required this.sentences,
    required this.nextAction,
    required this.sources,
    required this.steps,
    required this.searched,
    this.historyId,
    this.alternative,
  });

  final AnswerStatus status;
  final ListReason listReason;
  final List<AnswerSentence> sentences;
  final String nextAction;
  final List<SearchSource> sources;
  final List<SearchStep> steps;

  /// 찾지 못했을 때 찾아본 방법.
  final List<String> searched;

  /// 방금 받은 답의 기록 번호. 신고하고 평가할 때 쓴다. 기록하지 않은 답이면 null이다.
  final String? historyId;

  /// 두 답을 비교할 때만 있는 두 번째 답.
  final SearchAnswer? alternative;
}

class AnswerSentence {
  const AnswerSentence({required this.text, required this.sources});

  final String text;

  /// 이 문장이 근거로 든 출처의 [SearchSource.sid].
  final List<String> sources;
}

class SearchSource {
  const SearchSource({
    required this.sid,
    required this.title,
    required this.url,
    required this.expired,
    required this.documentId,
    required this.category,
    required this.description,
  });

  final String sid;
  final String title;
  final String url;
  final bool expired;

  /// 공지면 공지 번호, 교수진이나 식당이면 null이다.
  final String? documentId;
  final NoticeCategory? category;

  /// 공지가 아닌 출처의 설명(학과, 연구실 위치, 식당 위치).
  final String? description;
}

class SearchStep {
  const SearchStep({required this.label, required this.count});

  final String label;
  final int count;
}
