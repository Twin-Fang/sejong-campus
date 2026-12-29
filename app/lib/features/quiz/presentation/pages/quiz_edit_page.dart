import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../ai_connect/presentation/widgets/make_with_ai_row.dart';
import '../../../community/presentation/community_labels.dart' show attempt;
import '../../../game/presentation/game_labels.dart' show alertPath;
import '../../../game/presentation/widgets/game_parts.dart';
import '../../domain/entities/quiz.dart';
import '../../quiz_providers.dart';
import '../quiz_labels.dart';
import '../widgets/question_form.dart';
import '../widgets/quiz_parts.dart';

const _saveDelay = Duration(milliseconds: 700);
const _shownMissing = 3;
// 웹(web/components/Icon.tsx)과 같은 선이다
const _todoPath =
    'M9 5.5H6.5a1 1 0 0 0-1 1V19a1 1 0 0 0 1 1h11a1 1 0 0 0 1-1V6.5a1 1 0 0 0-1-1H15M9 4h6v3.5H9ZM9 13.5l2.2 2.2 4-4.2';

/// 지운 문제를 되돌릴 수 있는 동안에는 저장을 미룬다. 저장하면 그 문제의 사진이 서버에서 지워진다.
const _undoTime = Duration(milliseconds: 5500);

/// 퀴즈 만들기와 고치기.
class QuizEditPage extends ConsumerWidget {
  const QuizEditPage({super.key, required this.id, this.isFromAi = false});

  final String id;

  /// AI가 준 주소로 열었다.
  final bool isFromAi;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(quizProvider(id));
    if (async.value case final quiz? when !async.isReloading) {
      return _Editor(quiz, isAiDraft: isFromAi && !quiz.isCompleted);
    }
    return BackScaffold(
      title: '퀴즈 고치기',
      body: QuizLoaded(
        value: async,
        missing: '퀴즈를 찾지 못했어요',
        failed: '퀴즈를 불러오지 못했어요',
        onRetry: () => ref.invalidate(quizProvider(id)),
        builder: (_) => const SizedBox.shrink(),
      ),
    );
  }
}

/// 문제 목록과 문제 하나를 번갈아 보인다. 적는 대로 저장한다.
class _Editor extends ConsumerStatefulWidget {
  const _Editor(this.quiz, {required this.isAiDraft});

  final Quiz quiz;

  /// AI가 만든 초안이라 확인하고 완성하라고 알린다.
  final bool isAiDraft;

  @override
  ConsumerState<_Editor> createState() => _EditorState();
}

class _EditorState extends ConsumerState<_Editor> {
  // 화면을 닫은 뒤에도 마지막 저장을 마친다
  late final _repository = ref.read(quizRepositoryProvider);
  late final AppLifecycleListener _lifecycle;
  late QuizDraft _draft = widget.quiz.draft, _saved = _draft;
  late List<QuizMissing> _missing = widget.quiz.missing;
  late String _updatedAt = widget.quiz.updatedAt;

  /// 보냈지만 저장했는지 모르는 것. 이것부터 다시 보내야 내가 저장한 것을 남이 고친 것으로 보지 않는다.
  QuizDraft? _unsure;
  Future<bool>? _saving;
  Timer? _timer;
  DateTime _heldUntil = DateTime(0);

  /// 고치고 있는 문제. 목록을 보고 있으면 null이다.
  int? _at;

  /// 저장하지 못한 까닭. 저장했으면 비어 있다.
  String _failed = '';

  /// 다른 곳에서 고쳐서 저장을 멈췄다. 새 내용을 불러오면 다시 저장한다.
  bool _isChanged = false;

  /// "다 만들었어요"를 눌러 빠진 것을 알리는 중이다.
  bool _isChecked = false;
  bool _busy = false;

  List<QuizQuestion> get _questions => _draft.questions;

  bool get _isBlank => _questions.every(
    (it) => it.text.isEmpty && it.imageId == null && it.answers.isEmpty && it.choices.every((choice) => choice.isEmpty),
  );

  @override
  void initState() {
    super.initState();
    _repository;
    // 늦게 읽으면 처음 고친 것이 저장한 것이 되어 서버에 가지 않는다
    _saved = _draft;
    _lifecycle = AppLifecycleListener(onHide: _flush, onShow: _refresh);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    unawaited(_flush());
    super.dispose();
  }

  /// 바로 저장한다. 저장은 한 번에 하나씩 하고, 그사이 적은 것은 이어서 저장한다. 모두 저장했으면 참이다.
  Future<bool> _flush() {
    _timer?.cancel();
    if (_isChanged) return Future.value(false);
    if (identical(_saved, _draft) && _saving == null) return Future.value(true);
    return _saving ??= _save().whenComplete(() => _saving = null);
  }

  Future<bool> _save() async {
    try {
      while (!identical(_saved, _draft)) {
        final sending = _unsure ??= _draft;
        final quiz = await _repository.save(widget.quiz.id, sending, _updatedAt);
        _unsure = null;
        _updatedAt = quiz.updatedAt;
        _saved = sending;
        _missing = quiz.missing;
      }
      _failed = '';
      return true;
    } catch (error) {
      if (error case AppException(:final statusCode?) when statusCode < 500) _unsure = null;
      _isChanged = error is AppException && error.reason == 'QUIZ_CHANGED';
      _failed = _isChanged ? '' : errorMessageOf(error);
      return false;
    } finally {
      if (mounted) setState(() {});
    }
  }

  /// 앱으로 돌아왔을 때 저장하지 않은 것이 없으면, 그사이 다른 곳에서 고친 내용을 보인다.
  Future<void> _refresh() async {
    if (!await _flush()) return;
    final draft = _draft, updatedAt = _updatedAt;
    try {
      final quiz = await _repository.getQuiz(widget.quiz.id);
      if (mounted && quiz.updatedAt != updatedAt && identical(_draft, draft) && _updatedAt == updatedAt) _show(quiz);
    } on AppException {
      // 받지 못해도 저장할 때 서버가 다시 견준다
    }
  }

  Future<void> _reload() => attempt(context, () async {
    final quiz = await _repository.getQuiz(widget.quiz.id);
    if (mounted) _show(quiz);
  });

  void _show(Quiz quiz) => setState(() {
    _saved = _draft = quiz.draft;
    _missing = quiz.missing;
    _updatedAt = quiz.updatedAt;
    _isChanged = false;
    if ((_at ?? 0) >= _questions.length) _at = null;
  });

  void _change({String? title, List<QuizQuestion>? questions}) {
    setState(() => _draft = (title: title ?? _draft.title, questions: questions ?? _questions));
    _timer?.cancel();
    final held = _heldUntil.difference(DateTime.now());
    _timer = Timer(held > _saveDelay ? held : _saveDelay, _flush);
  }

  void _add() {
    if (_questions.length >= quizMaxQuestions) {
      return showErrorNotice(context, '문제는 $quizMaxQuestions개까지 만들 수 있어요.');
    }
    final kind = _at == null ? _questions.lastOrNull?.kind : _questions[_at!].kind;
    _change(
      questions: [
        ..._questions,
        QuizQuestion(kind: kind ?? QuizKind.choice),
      ],
    );
    setState(() => _at = _questions.length - 1);
  }

  void _remove(int at) {
    final removed = _questions[at];
    _heldUntil = DateTime.now().add(_undoTime);
    setState(() => _at = null);
    _change(questions: [..._questions]..removeAt(at));
    showNotice(
      context,
      '문제를 지웠어요',
      kind: NoticeKind.undone,
      actionLabel: '되돌리기',
      onAction: () {
        if (!mounted) return;
        _change(questions: [..._questions]..insert(at.clamp(0, _questions.length), removed));
      },
    );
  }

  void _moveUp(int at) {
    _change(
      questions: [..._questions]
        ..insert(at - 1, _questions[at])
        ..removeAt(at + 1),
    );
    setState(() => _at = at - 1);
  }

  Future<void> _back() async {
    if (_at != null) {
      FocusManager.instance.primaryFocus?.unfocus();
      return setState(() => _at = null);
    }
    if (!await _flush()) {
      if (!mounted) return;
      final leaves = await showConfirmDialog(
        context,
        title: '저장하지 못한 내용이 있어요',
        message: '지금 나가면 마지막으로 저장한 뒤에 적은 내용이 사라져요.',
        closeLabel: '계속 쓰기',
        confirmLabel: '나가기',
      );
      if (!leaves) return;
    }
    if (mounted) _leave();
  }

  void _leave() => context.canPop() ? context.pop() : context.go(quizzesPath);

  Future<void> _finish() async {
    setState(() => _busy = true);
    final isSaved = await _flush();
    if (!mounted) return;
    if (isSaved && _missing.isEmpty && await attempt(context, () => _repository.complete(widget.quiz.id))) {
      if (!mounted) return;
      showNotice(context, '다 만들었어요. 이제 방을 열 수 있어요');
      return _leave();
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _isChecked = isSaved;
    });
  }

  @override
  Widget build(BuildContext context) {
    final at = _at, count = _questions.length;
    return BackScaffold(
      title: at == null ? '퀴즈 고치기' : '${at + 1}번 문제',
      subtitle: '${at == null ? '' : '전체 $count문제 · '}${_isChanged ? '저장을 멈췄어요' : '적는 대로 저장해요'}',
      onBack: _back,
      // 문제를 고치다 내려가 있어도 저장을 멈춘 것이 보이게 한다
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_isChanged) _changedBox(context),
          Expanded(
            child: GameLayout(
              // 목록과 문제를 오갈 때 앞 화면에서 내린 만큼을 이어받지 않는다
              key: ValueKey((at, _isChecked)),
              footer: [
                if (at == null)
                  AppButton(label: '다 만들었어요', onPressed: _busy ? null : _finish)
                else if (at < count - 1)
                  AppButton(label: '다음 문제 고치기', onPressed: () => setState(() => _at = at + 1))
                else
                  AppButton(label: '문제 더하기', onPressed: _add),
              ],
              children: [
                if (_failed.isNotEmpty) ...[
                  RoomStrip(icon: alertPath, text: '저장하지 못했어요. $_failed'),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: AppLinkButton(label: '다시 시도하기', onPressed: _flush),
                    ),
                  ),
                ],
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
                  child: at == null ? _outline(context) : _question(at),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _question(int at) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      QuestionForm(
        key: ValueKey(at),
        question: _questions[at],
        number: at + 1,
        onChanged: (question) => _change(questions: [..._questions]..[at] = question),
      ),
      const SizedBox(height: AppSpace.s28),
      Wrap(
        spacing: AppSpace.s8,
        runSpacing: AppSpace.s8,
        children: [
          AppButton(label: '앞으로 옮기기', neutral: true, compact: true, onPressed: at == 0 ? null : () => _moveUp(at)),
          AppButton(label: '문제 지우기', neutral: true, compact: true, onPressed: () => _remove(at)),
        ],
      ),
    ],
  );

  Widget _outline(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.quiz.hiddenReason case final reason?) ...[
          GameHint(hiddenQuizText(reason)),
          const SizedBox(height: AppSpace.s14),
        ],
        if (widget.isAiDraft) _aiDraftBox(context),
        if ((_isChecked || widget.isAiDraft) && _missing.isNotEmpty) _missingBox(context),
        QuizField(
          semanticsLabel: '퀴즈 제목',
          hint: '퀴즈 제목을 적어 주세요',
          text: _draft.title,
          maxLength: quizTitleLength,
          onChanged: (title) => _change(title: title),
        ),
        if (_isBlank) ...[const SizedBox(height: AppSpace.s8), const MakeWithAiRow(side: 0)],
        const SizedBox(height: AppSpace.s20),
        Semantics(header: true, child: Text('문제 ${_questions.length}개', style: textTheme.titleLarge)),
        for (final (index, question) in _questions.indexed) ...[_outlineRow(context, index, question), const Divider()],
        if (_questions.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpace.s12),
            child: GameHint('‘문제 더하기’를 눌러 첫 문제를 만들어 보세요'),
          ),
        QuizAddButton(label: '문제 더하기', onPressed: _add),
      ],
    );
  }

  Widget _outlineRow(BuildContext context, int index, QuizQuestion question) {
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: () => setState(() => _at = index),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Row(
          spacing: AppSpace.s12,
          children: [
            SizedBox(
              width: 24,
              child: Text(
                '${index + 1}',
                textAlign: TextAlign.center,
                style: textTheme.bodyLarge?.copyWith(fontWeight: AppFont.extraBold),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      question.text.isEmpty ? '문제를 적어 주세요' : question.text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyLarge,
                    ),
                    Text(
                      [
                        question.kind.label,
                        '${question.seconds}초',
                        if (question.imageId != null) '사진',
                        if (question.explanation.isNotEmpty) '해설',
                      ].join(' · '),
                      style: textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _aiDraftBox(BuildContext context) {
    final colors = context.colors, style = Theme.of(context).textTheme.bodyLarge?.copyWith(fontSize: AppFont.s15);
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpace.s12),
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s14),
      decoration: BoxDecoration(color: colors.bgBrandWeak, borderRadius: BorderRadius.circular(AppRadius.r3)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpace.s12,
        children: [
          LineIcon(_todoPath, color: colors.fgBrand),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('AI가 만든 초안이에요', style: style?.copyWith(fontWeight: AppFont.bold)),
                Text(keepWords('문제와 정답을 확인하고 완성해 주세요.'), style: style),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _changedBox(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyLarge?.copyWith(fontSize: AppFont.s15);
    return Semantics(
      liveRegion: true,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s12),
        decoration: BoxDecoration(
          color: context.colors.bgCriticalWeak,
          borderRadius: BorderRadius.circular(AppRadius.r3),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('다른 곳에서 고친 내용이 있어요', style: style?.copyWith(fontWeight: AppFont.bold)),
            Text(keepWords('불러오면 여기서 저장하지 못한 내용은 사라져요.'), style: style),
            const SizedBox(height: AppSpace.s10),
            AppButton(label: '새 내용 불러오기', neutral: true, compact: true, onPressed: _reload),
          ],
        ),
      ),
    );
  }

  Widget _missingBox(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyLarge?.copyWith(fontSize: AppFont.s15);
    return Semantics(
      liveRegion: true,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpace.s12),
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s12),
        decoration: BoxDecoration(
          color: context.colors.bgCriticalWeak,
          borderRadius: BorderRadius.circular(AppRadius.r3),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('조금만 더 채우면 돼요', style: style),
            for (final (:number, :message) in _missing.take(_shownMissing))
              InkWell(
                onTap: number == null ? null : () => setState(() => _at = number - 1),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 36),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    heightFactor: 1,
                    child: Text(
                      keepWords(message),
                      style: style?.copyWith(decoration: number == null ? null : TextDecoration.underline),
                    ),
                  ),
                ),
              ),
            if (_missing.length > _shownMissing)
              Text('외 ${_missing.length - _shownMissing}개', style: Theme.of(context).textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }
}
