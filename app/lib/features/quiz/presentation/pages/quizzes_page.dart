import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_line_tabs.dart';
import '../../../../core/widgets/app_svg.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/refetch_on_return.dart';
import '../../../../core/widgets/section_failed.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../ai_connect/presentation/widgets/make_with_ai_row.dart';
import '../../../community/presentation/community_labels.dart' show attempt;
import '../../../community/presentation/widgets/choice_sheet.dart';
import '../../../game/presentation/game_labels.dart' show morePath;
import '../../../game/presentation/widgets/code_sheet.dart';
import '../../../game/presentation/widgets/game_parts.dart';
import '../../../menu/domain/entities/app_feature.dart';
import '../../domain/entities/quiz.dart';
import '../../quiz_providers.dart';
import '../quiz_labels.dart';
import '../widgets/quiz_parts.dart';

const _side = EdgeInsets.symmetric(horizontal: AppSpace.s20);
const _copy = ' 복사본';

enum _Filter {
  all('전체'),
  done('다 만든 퀴즈'),
  draft('만드는 중');

  const _Filter(this.label);

  final String label;

  bool shows(QuizSummary quiz) => this == all || (this == done) == quiz.isCompleted;
}

enum _Action { edit, copy, delete }

/// 퀴즈 첫 화면: 진행하던 방, 코드로 들어가기, 지난 결과, 내 퀴즈.
class QuizzesPage extends ConsumerStatefulWidget {
  const QuizzesPage({super.key});

  @override
  ConsumerState<QuizzesPage> createState() => _QuizzesPageState();
}

class _QuizzesPageState extends ConsumerState<QuizzesPage> {
  var _filter = _Filter.all;
  bool _busy = false;

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    await attempt(context, action);
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _make() => _run(() async {
    final quiz = await ref.read(quizRepositoryProvider).create((title: '', questions: const [QuizQuestion()]));
    // 돌아올 때까지 기다리면 그동안 버튼이 눌리지 않는다
    if (mounted) context.push(quizPath(quiz.id)).ignore();
  });

  Future<void> _enterCode() async {
    final repository = ref.read(quizRepositoryProvider);
    final path = await showAppBottomSheet<String>(
      context,
      builder: (_) => CodeSheet(
        title: '방 코드를 적어 주세요',
        message: '방장의 화면에 있는 네 글자예요.',
        find: (code) async => quizRoomPath(await repository.findByCode(code)),
      ),
    );
    if (path != null && mounted) await context.push(path);
  }

  Future<void> _openMenu(QuizSummary quiz) async {
    final action = await showChoiceSheet<_Action>(
      context,
      title: quizTitleOf(quiz.title),
      choices: const [
        (value: _Action.edit, label: '고치기', detail: null),
        (value: _Action.copy, label: '복사해서 새로 만들기', detail: '문제를 그대로 가져와요'),
        (value: _Action.delete, label: '지우기', detail: null),
      ],
    );
    if (!mounted) return;
    switch (action) {
      case _Action.edit:
        await context.push(quizPath(quiz.id));
      case _Action.copy:
        await _duplicate(quiz);
      case _Action.delete:
        await _delete(quiz);
      case null:
    }
  }

  Future<void> _duplicate(QuizSummary quiz) => _run(() async {
    final repository = ref.read(quizRepositoryProvider), draft = (await repository.getQuiz(quiz.id)).draft;
    final title = draft.title.characters.take(quizTitleLength - _copy.length);
    await repository.create((title: '$title$_copy', questions: draft.questions));
    if (!mounted) return;
    showNotice(context, '복사했어요');
    ref.invalidate(quizzesProvider);
  });

  Future<void> _delete(QuizSummary quiz) async {
    final confirmed = await showConfirmDialog(
      context,
      title: '퀴즈를 지울까요?',
      message: '${quiz.questionCount}문제가 함께 사라져요. 이미 만든 방의 지난 결과는 그대로 남아요.',
      confirmLabel: '지우기',
    );
    if (!confirmed || !mounted) return;
    await _run(() async {
      await ref.read(quizRepositoryProvider).delete(quiz.id);
      if (!mounted) return;
      showNotice(context, '퀴즈를 지웠어요', kind: NoticeKind.undone);
      ref.invalidate(quizzesProvider);
    });
  }

  @override
  Widget build(BuildContext context) => RefetchOnReturn(
    path: quizzesPath,
    onReturn: () {
      ref.invalidate(quizzesProvider);
      ref.invalidate(hostingRoomsProvider);
    },
    child: BackScaffold(
      title: '퀴즈',
      body: GameLayout(
        footer: [AppButton(label: '퀴즈 만들기', onPressed: _busy ? null : _make)],
        children: [
          const _Hosting(),
          GameRow(
            icon: doorPath,
            label: '코드로 들어가기',
            detail: '방장이 알려 준 네 글자로 바로 들어가요',
            detailLines: 2,
            onTap: _enterCode,
          ),
          GameRow(
            icon: clockPath,
            label: '지난 결과',
            detail: '내가 만들거나 푼 퀴즈의 순위와 해설을 다시 봐요',
            detailLines: 2,
            onTap: () => context.push(quizResultsPath),
          ),
          const MakeWithAiRow(),
          ..._mine(context),
        ],
      ),
    ),
  );

  List<Widget> _mine(BuildContext context) {
    final async = ref.watch(quizzesProvider), quizzes = async.isReloading ? null : async.value;
    if (quizzes == null) {
      return [
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s24, AppSpace.s20, 0),
          child: async.hasError && !async.isLoading
              ? SectionFailed(
                  '내 퀴즈를 불러오지 못했어요. ${errorMessageOf(async.error!)}',
                  onRetry: () => ref.invalidate(quizzesProvider),
                )
              : const Column(children: [SkeletonRow(), SkeletonRow(), SkeletonRow()]),
        ),
      ];
    }
    if (quizzes.isEmpty) return const [QuizEmpty(title: '첫 퀴즈를 만들어 보세요', message: 'O/X, 객관식, 단답형 문제를 섞을 수 있어요')];
    final shown = [...quizzes.where(_filter.shows)];
    return [
      const RoomHeading('내 퀴즈'),
      Padding(
        padding: _side,
        child: AppLineTabs(
          options: [for (final filter in _Filter.values) (filter, filter.label)],
          selected: _filter,
          onSelect: (filter) => setState(() => _filter = filter),
        ),
      ),
      for (final quiz in shown) ...[_row(context, quiz), const Divider(indent: AppSpace.s20, endIndent: AppSpace.s20)],
      if (shown.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s28),
          child: GameHint('아직 여기에 넣을 퀴즈가 없어요'),
        ),
    ];
  }

  Widget _row(BuildContext context, QuizSummary quiz) {
    final colors = context.colors, textTheme = Theme.of(context).textTheme, title = quizTitleOf(quiz.title);
    return InkWell(
      onTap: () => context.push(quizPath(quiz.id)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s10, AppSpace.s8, AppSpace.s10),
        child: Row(
          spacing: AppSpace.s8,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(keepWords(title), style: textTheme.bodyLarge?.copyWith(fontWeight: AppFont.bold)),
                  Text(
                    keepWords(quiz.hiddenReason == null ? aboutQuiz(quiz) : hiddenQuizText(quiz.hiddenReason!)),
                    style: textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            if (quiz.hiddenReason == null)
              quiz.isCompleted
                  ? AppButton(
                      label: '방 열기',
                      neutral: true,
                      compact: true,
                      onPressed: () => context.push(quizOpenPath(quiz.id)),
                    )
                  : Text(
                      '만드는 중',
                      style: textTheme.bodyMedium?.copyWith(color: colors.fgBrand, fontWeight: AppFont.bold),
                    ),
            IconButton(
              tooltip: '$title 더 보기',
              onPressed: _busy ? null : () => _openMenu(quiz),
              icon: const LineIcon(morePath, size: 20),
            ),
          ],
        ),
      ),
    );
  }
}

/// 만들어 두고 나온 방. 없거나 받지 못하면 자리를 차지하지 않는다.
class _Hosting extends ConsumerWidget {
  const _Hosting();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(hostingRoomsProvider), found = async.isReloading ? null : async.value;
    if (found == null || found.rooms.isEmpty) return const SizedBox.shrink();
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const RoomHeading('진행하던 방'),
        for (final room in found.rooms)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s10),
            child: Row(
              spacing: AppSpace.s8,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(keepWords(room.name), style: textTheme.bodyLarge?.copyWith(fontWeight: AppFont.bold)),
                      room.isConnected
                          ? Text(keepWords('다른 화면에서 진행하고 있어요'), style: textTheme.bodyMedium)
                          : Countdown(
                              until: room.deadline,
                              now: () => found.clock.now,
                              builder: (_, left) =>
                                  Text(keepWords('${waitText(left)} 안에 돌아가면 이어서 할 수 있어요'), style: textTheme.bodyMedium),
                            ),
                    ],
                  ),
                ),
                AppButton(label: '돌아가기', compact: true, onPressed: () => context.push(quizRoomPath(room.id))),
              ],
            ),
          ),
      ],
    );
  }
}

/// 퀴즈 그림과 글, 할 일 하나.
class QuizEmpty extends StatelessWidget {
  const QuizEmpty({super.key, required this.title, required this.message, this.actionLabel, this.onAction});

  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: 64),
      child: Column(
        spacing: AppSpace.s6,
        children: [
          AppSvg(AppFeature.quiz.icon, height: 72),
          Text(keepWords(title), textAlign: TextAlign.center, style: textTheme.titleLarge),
          Text(keepWords(message), textAlign: TextAlign.center, style: textTheme.bodyMedium),
          if (actionLabel case final label?)
            Padding(
              padding: const EdgeInsets.only(top: AppSpace.s10),
              child: AppButton(label: label, compact: true, onPressed: onAction),
            ),
        ],
      ),
    );
  }
}
