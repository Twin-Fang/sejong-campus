import '../entities/past_question.dart';
import '../entities/search_answer.dart';

/// 질문하고 답을 받는 약속. 실패하면 AppException을 던진다.
abstract interface class SearchRepository {
  Future<SearchAnswer> ask(String question);

  /// 오래된 질문부터 온다.
  Future<List<PastQuestion>> getHistory();
}
