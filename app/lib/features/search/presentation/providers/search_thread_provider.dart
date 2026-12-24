import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_provider.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../domain/entities/answer_feedback.dart';
import '../../domain/entities/answer_report_reason.dart';
import '../../domain/entities/search_answer.dart';
import '../../search_providers.dart';

/// 묻고 답하기 한 번. [answer]와 [error]가 모두 없으면 답을 기다리는 중이다.
class SearchTurn {
  const SearchTurn({
    required this.id,
    required this.question,
    this.askedAt,
    this.answer,
    this.error,
    this.historyId,
    this.reported = false,
    this.feedback = const AnswerFeedback(),
    this.isChosen = false,
  });

  final int id;
  final String question;

  /// 서버에서 불러온 지난 질문에만 있다.
  final DateTime? askedAt;
  final SearchAnswer? answer;
  final Object? error;

  /// 신고하고 평가할 때 쓰는 기록 번호. 기록하지 않은 답이면 null이다.
  final String? historyId;
  final bool reported;
  final AnswerFeedback feedback;

  /// 두 답 가운데 하나를 골라 [answer]에 고른 답만 남았는지.
  final bool isChosen;

  bool get isLoading => answer == null && error == null;

  /// 아직 고르지 않았을 때 [answer]와 견줄 두 번째 답.
  SearchAnswer? get alternative => isChosen ? null : answer?.alternative;

  SearchTurn copyWith({SearchAnswer? answer, bool? reported, AnswerFeedback? feedback, bool? isChosen}) => SearchTurn(
    id: id,
    question: question,
    askedAt: askedAt,
    answer: answer ?? this.answer,
    error: error,
    historyId: historyId,
    reported: reported ?? this.reported,
    feedback: feedback ?? this.feedback,
    isChosen: isChosen ?? this.isChosen,
  );
}

class SearchThread {
  const SearchThread({this.turns = const [], this.isLoadingHistory = false, this.historyError});

  final List<SearchTurn> turns;
  final bool isLoadingHistory;
  final Object? historyError;

  bool get isBusy => turns.any((turn) => turn.isLoading);
}

/// 지난 질문과 답. 답을 기다리다 검색을 닫아도 남아 있게 계속 살려 둔다. 앞서 로그인한 학생의 질문이 남지 않게 로그인이 바뀌면 처음부터 다시 만든다.
final searchThreadProvider = NotifierProvider<SearchThreadNotifier, SearchThread>(SearchThreadNotifier.new);

class SearchThreadNotifier extends Notifier<SearchThread> {
  var _nextId = 0;

  @override
  SearchThread build() {
    final session = ref.watch(sessionStoreProvider);
    session.addListener(ref.invalidateSelf);
    ref.onDispose(() => session.removeListener(ref.invalidateSelf));
    if (!session.isLoggedIn) return const SearchThread();
    _loadHistory();
    return const SearchThread(isLoadingHistory: true);
  }

  Future<void> retryHistory() async {
    if (state.isBusy) return;
    // 이미 답을 받은 질문은 서버의 지난 질문에도 들어 있어서, 새로 받으면 화면의 것을 뺀다
    final recorded = {
      for (final turn in state.turns)
        if (turn.answer case final answer? when answer.status != AnswerStatus.listOnly) turn.id,
    };
    state = SearchThread(turns: state.turns, isLoadingHistory: true);
    await _loadHistory(recorded);
  }

  Future<void> _loadHistory([Set<int> recorded = const {}]) async {
    final ref = this.ref;
    try {
      final rows = await ref.read(searchRepositoryProvider).getHistory();
      if (!ref.mounted) return;
      final past = [
        for (final row in rows)
          SearchTurn(
            id: _nextId++,
            question: row.question,
            askedAt: row.askedAt,
            answer: row.answer,
            historyId: row.id,
            reported: row.reported,
            feedback: row.feedback,
          ),
      ];
      // 불러오는 동안 새로 물은 것은 지난 질문 뒤에 둔다
      state = SearchThread(turns: [...past, ...state.turns.where((turn) => !recorded.contains(turn.id))]);
    } catch (error) {
      if (ref.mounted) {
        state = SearchThread(turns: state.turns, historyError: error);
      }
    }
  }

  /// 앞 질문의 답을 기다리는 동안에는 보내지 않고 false를 돌려준다.
  bool ask(String question) {
    if (state.isBusy) return false;
    final turn = SearchTurn(id: _nextId++, question: question);
    _setTurns([...state.turns, turn]);
    _run(turn);
    return true;
  }

  void retry(SearchTurn turn) {
    if (state.isBusy) return;
    final again = SearchTurn(id: turn.id, question: turn.question);
    _put(again);
    _run(again);
  }

  /// 신고하지 못하면 AppException을 던진다.
  Future<void> report(SearchTurn turn, AnswerReportReason reason) async {
    final ref = this.ref;
    await ref.read(searchRepositoryProvider).report(turn.historyId!, reason);
    if (!ref.mounted) return;
    _change(turn.id, (now) => now.copyWith(reported: true));
  }

  /// 바로 바꿔 보여 주고, 저장하지 못하면 되돌린 뒤 AppException을 던진다.
  Future<void> rate(SearchTurn turn, AnswerFeedback feedback) async {
    final ref = this.ref;
    _change(turn.id, (now) => now.copyWith(feedback: feedback));
    try {
      await ref.read(searchRepositoryProvider).rate(turn.historyId!, feedback);
    } catch (_) {
      if (ref.mounted) _change(turn.id, (now) => now.copyWith(feedback: turn.feedback));
      rethrow;
    }
  }

  /// 고른 답만 남긴다. 저장하지 못하면 두 답을 그대로 두고 AppException을 던진다.
  Future<void> choose(SearchTurn turn, AnswerVersion version) async {
    final ref = this.ref;
    await ref.read(searchRepositoryProvider).choose(turn.historyId!, version);
    if (!ref.mounted) return;
    final answer = version == AnswerVersion.candidate ? turn.alternative : turn.answer;
    _change(turn.id, (now) => now.copyWith(answer: answer, isChosen: true));
  }

  Future<void> _run(SearchTurn turn) async {
    final ref = this.ref;
    try {
      final answer = await ref.read(searchRepositoryProvider).ask(turn.question);
      if (!ref.mounted) return;
      _put(SearchTurn(id: turn.id, question: turn.question, answer: answer, historyId: answer.historyId));
      AppHaptics.success();
      // 남은 질문 수를 새로 받는다
      ref.invalidate(meProvider);
    } catch (error) {
      if (ref.mounted) {
        _put(SearchTurn(id: turn.id, question: turn.question, error: error));
        AppHaptics.error();
      }
    }
  }

  // 서버를 기다리는 동안 바뀐 다른 값을 덮지 않게 지금 값에서 바꾼다
  void _change(int id, SearchTurn Function(SearchTurn now) change) =>
      _setTurns([for (final turn in state.turns) turn.id == id ? change(turn) : turn]);

  void _put(SearchTurn next) => _setTurns([for (final turn in state.turns) turn.id == next.id ? next : turn]);

  void _setTurns(List<SearchTurn> turns) =>
      state = SearchThread(turns: turns, isLoadingHistory: state.isLoadingHistory, historyError: state.historyError);
}
