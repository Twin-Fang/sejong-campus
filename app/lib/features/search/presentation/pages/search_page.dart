import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/format.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../providers/search_thread_provider.dart';
import '../widgets/composer.dart';
import '../widgets/turn_view.dart';

const _example = '이번 주에 마감하는 장학금 알려줘';
const _padding = EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s16, AppSpace.s20, AppSpace.s16);

/// 질문 화면. 지난 질문 아래에 새 질문과 답이 쌓이고, 질문 칸은 아래에 붙어 있다.
class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key, this.question});

  /// 주소의 ?q= 값. 다른 화면에서 질문을 들고 왔을 때 있다.
  final String? question;

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  final _input = TextEditingController();
  final _lastTurn = GlobalKey();
  var _exampleUsed = false;

  @override
  void initState() {
    super.initState();
    _takeQuestion();
  }

  @override
  void didUpdateWidget(SearchPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.question != oldWidget.question) _takeQuestion();
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _takeQuestion() {
    final question = widget.question?.trim() ?? '';
    if (question.isEmpty) return;
    // 화면을 그리는 도중에는 상태와 주소를 바꿀 수 없다
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _ask(question);
      // 주소에서 지워야 같은 질문을 다시 들고 와도 묻고, 다시 그릴 때 또 묻지 않는다
      context.go('/search');
    });
  }

  void _ask(String question) {
    if (Composer.canSend(question) && ref.read(searchThreadProvider.notifier).ask(question)) {
      _input.clear();
      FocusManager.instance.primaryFocus?.unfocus();
    } else {
      // 지금 보낼 수 없는 질문은 칸에 남긴다
      _input.text = question;
    }
  }

  void _showLastTurn() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final turn = _lastTurn.currentContext;
      if (turn != null) {
        Scrollable.ensureVisible(turn, duration: AppMotion.of(turn, AppMotion.normal));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(searchThreadProvider.select((thread) => thread.turns.length), (_, _) => _showLastTurn());
    final thread = ref.watch(searchThreadProvider);
    final me = ref.watch(meProvider).value;
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final note = textTheme.bodyMedium?.copyWith(color: colors.fgSubtle);
    return Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              padding: _padding,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: _turns(context, thread, constraints.maxHeight - _padding.vertical),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s4, AppSpace.s20, AppSpace.s10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpace.s8,
            children: [
              if (!_exampleUsed && !thread.isBusy && !thread.turns.any((turn) => turn.question == _example))
                AppChip(
                  label: _example,
                  selected: false,
                  onTap: () {
                    setState(() => _exampleUsed = true);
                    _ask(_example);
                  },
                ),
              Composer(controller: _input, busy: thread.isBusy, onAsk: _ask),
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: AppSpace.s12,
                  children: [
                    Text('질문마다 따로 답해요', style: note),
                    if (me != null)
                      Text(switch (me.credit) {
                        final credit? => '남은 크레딧 ${commaText(credit)} · 질문 ${commaText(me.remainingToday)}번',
                        null => '남은 질문 ${commaText(me.remainingToday)}번',
                      }, style: note),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _turns(BuildContext context, SearchThread thread, double viewport) {
    final textTheme = Theme.of(context).textTheme;
    final historyError = thread.historyError;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s40,
      children: [
        if (thread.isLoadingHistory)
          const Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: AppSpace.s12,
            children: [Skeleton(width: 200, height: 40), Skeleton(), Skeleton()],
          ),
        if (historyError != null)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.s12,
            children: [
              Text(errorMessageOf(historyError), style: textTheme.bodyMedium),
              AppButton(
                label: '다시 시도',
                neutral: true,
                onPressed: () => ref.read(searchThreadProvider.notifier).retryHistory(),
              ),
            ],
          ),
        if (!thread.isLoadingHistory && historyError == null && thread.turns.isEmpty)
          Text('궁금한 걸 물어보면 질문과 답이 여기에 쌓여요.', style: textTheme.bodyMedium),
        for (final (index, turn) in thread.turns.indexed)
          // 마지막 질문이 화면 위까지 올라가고 답이 그 아래에 채워지도록 자리를 비워 둔다
          index == thread.turns.length - 1
              ? ConstrainedBox(
                  key: _lastTurn,
                  constraints: BoxConstraints(minHeight: viewport < 0 ? 0 : viewport),
                  child: _turn(turn),
                )
              : _turn(turn),
      ],
    );
  }

  Widget _turn(SearchTurn turn) =>
      TurnView(key: ValueKey(turn.id), turn: turn, onRetry: () => ref.read(searchThreadProvider.notifier).retry(turn));
}
