import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/format.dart';
import '../../../../core/network/dio_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/theme/drop_motion.dart';
import '../../../../core/widgets/swipe_back_page.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/search_drop.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../auth/presentation/ask_login.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../me/presentation/widgets/credit_coin.dart';
import '../providers/search_thread_provider.dart';
import '../widgets/composer.dart';
import '../widgets/search_reveal.dart';
import '../widgets/search_start.dart';
import '../widgets/turn_view.dart';

const _closePath = 'M6 6l12 12M18 6L6 18';
const _padding = EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s16);

/// 검색 화면. 처음에는 물어볼 만한 것과 지난 질문을 보이고, 묻거나 지난 질문을 고르면 질문과 답을 보인다.
class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key, this.origin, this.question});

  /// 물결이 퍼지기 시작하는 자리. 하단 탭의 돋보기로 열지 않았으면 없다.
  final Offset? origin;

  /// 질문 칸에 미리 적어 둘 글. 보내지는 않는다.
  final String? question;

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  late final _input = TextEditingController(text: widget.question);
  final _focus = FocusNode();
  final _field = GlobalKey();
  final _shownTurn = GlobalKey();
  Animation<double>? _route;
  bool _settled = false;

  /// 보고 있는 질문. 없으면 첫 모습이다.
  int? _shown;

  @override
  void initState() {
    super.initState();
    // "동작 줄이기"에서는 처음부터 다 열려 있다
    WidgetsBinding.instance.addPostFrameCallback((_) => _onRoute());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ownMotionOf(context);
    if (route == _route) return;
    _route?.removeListener(_onRoute);
    _route = route..addListener(_onRoute);
  }

  @override
  void dispose() {
    _route?.removeListener(_onRoute);
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// 질문 칸이 다 펴지면 키보드를 올린다. 로그인 전에는 예시를 가리지 않게 올리지 않는다.
  void _onRoute() {
    final route = _route;
    if (!mounted || _settled || route == null || route.status == AnimationStatus.reverse) return;
    if (DropMotion.seconds(route.value) < DropMotion.settled) return;
    _settled = true;
    if (ref.read(sessionTokenProvider) != null) _focus.requestFocus();
  }

  void _close() {
    _focus.unfocus();
    context.canPop() ? context.pop() : context.go('/');
  }

  void _ask(String question) {
    if (ref.read(sessionTokenProvider) != null) return _send(question);
    _input.text = question;
    askLogin(
      context,
      title: '로그인하고 답을 받아 보세요',
      message: '적은 질문은 그대로 두었다가 로그인하면 바로 물어볼게요.',
      onLoggedIn: () {
        if (mounted) _send(question);
      },
    );
  }

  void _send(String question) {
    if (Composer.canSend(question) && ref.read(searchThreadProvider.notifier).ask(question)) {
      _input.clear();
      _show(ref.read(searchThreadProvider).turns.last.id);
    } else {
      // 지금 보낼 수 없는 질문은 칸에 남긴다
      _input.text = question;
    }
  }

  void _show(int id) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _shown = id);
    _scrollToShown();
  }

  /// 로그인이 풀리면 질문이 모두 비워진다. 첫 모습으로 돌아가고, 답을 받지 못한 질문은 칸에 남기고 로그인을 묻는다.
  void _onLoggedOut(SearchThread? before) {
    final shown = before?.turns.where((turn) => turn.id == _shown).firstOrNull;
    if (shown == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() => _shown = null);
      if (shown.answer == null) _ask(shown.question);
    });
  }

  void _scrollToShown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final turn = _shownTurn.currentContext;
      if (turn != null) Scrollable.ensureVisible(turn, duration: AppMotion.of(turn, AppMotion.normal));
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(searchThreadProvider, (before, now) {
      if (!ref.read(sessionStoreProvider).isLoggedIn) {
        _onLoggedOut(before);
      } else if (before?.turns.length != now.turns.length) {
        // 보는 동안 지난 질문이 위에 끼어들면 보던 자리로 다시 간다
        _scrollToShown();
      }
    });
    final thread = ref.watch(searchThreadProvider);
    final me = ref.watch(meProvider).value;
    final colors = context.colors;
    final note = Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.fgSubtle);
    final route = _route ?? kAlwaysCompleteAnimation;
    final screen = MediaQuery.sizeOf(context);
    final origin = widget.origin ?? Offset(screen.width / 2, screen.height - AppSpace.s40 * 2);
    final history = _history(context, thread);
    return SearchReveal(
      route: route,
      origin: origin,
      field: _field,
      child: Scaffold(
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Rise(
                order: 0,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.s8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(tooltip: '닫기', onPressed: _close, icon: const LineIcon(_closePath)),
                      const CreditCoin(prefix: '크레딧 '),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: _shown == null
                    ? SearchStart(
                        turns: thread.turns,
                        busy: thread.isBusy,
                        history: history,
                        onAsk: _ask,
                        onPick: _show,
                      )
                    : LayoutBuilder(
                        builder: (context, constraints) => SingleChildScrollView(
                          padding: _padding,
                          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                          child: _turns(thread, history, constraints.maxHeight - _padding.vertical),
                        ),
                      ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s4, AppSpace.s20, AppSpace.s10),
                child: Column(
                  spacing: AppSpace.s8,
                  children: [
                    Composer(
                      controller: _input,
                      focusNode: _focus,
                      fieldKey: _field,
                      drop: SearchDropPainter(
                        route: route,
                        origin: origin,
                        field: _field,
                        colors: colors,
                        inField: true,
                      ),
                      contents: DropMotion.part(route, DropMotion.hint, DropMotion.hintLength),
                      busy: thread.isBusy,
                      onAsk: _ask,
                    ),
                    SizedBox(
                      width: double.infinity,
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        spacing: AppSpace.s12,
                        children: [
                          Text('질문마다 따로 답해요', style: note),
                          // 크레딧이 있으면 위의 동전이 알려 준다
                          if (me != null && me.credit == null)
                            Text('남은 질문 ${commaText(me.remainingToday)}번', style: note)
                          else if (me != null && me.freeQuestions > 0)
                            Text('오늘 무료 질문 ${commaText(me.freeQuestions)}번 남았어요', style: note),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 지난 질문을 받는 중이거나 받지 못했을 때의 안내.
  Widget? _history(BuildContext context, SearchThread thread) {
    if (thread.isLoadingHistory) return const Column(spacing: AppSpace.s12, children: [Skeleton(), Skeleton()]);
    final error = thread.historyError;
    if (error == null) return null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s12,
      children: [
        Text(errorMessageOf(error), style: Theme.of(context).textTheme.bodyMedium),
        AppButton(
          label: '다시 시도하기',
          neutral: true,
          onPressed: () => ref.read(searchThreadProvider.notifier).retryHistory(),
        ),
      ],
    );
  }

  Widget _turns(SearchThread thread, Widget? history, double viewport) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpace.s40,
    children: [
      ?history,
      for (final (index, turn) in thread.turns.indexed)
        // 마지막 질문이 화면 위까지 올라가고 답이 그 아래에 채워지도록 자리를 비워 둔다
        ConstrainedBox(
          key: turn.id == _shown ? _shownTurn : ValueKey(turn.id),
          constraints: BoxConstraints(minHeight: index == thread.turns.length - 1 && viewport > 0 ? viewport : 0),
          child: TurnView(
            turn: turn,
            onRetry: () {
              AppHaptics.light();
              ref.read(searchThreadProvider.notifier).retry(turn);
            },
            onReport: (reason) => ref.read(searchThreadProvider.notifier).report(turn, reason),
            onRate: (feedback) => ref.read(searchThreadProvider.notifier).rate(turn, feedback),
            onChoose: (version) => ref.read(searchThreadProvider.notifier).choose(turn, version),
          ),
        ),
    ],
  );
}
