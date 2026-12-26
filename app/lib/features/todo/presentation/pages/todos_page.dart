import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_refresh_view.dart';
import '../../../../core/widgets/app_row.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/refetch_on_return.dart';
import '../../../../core/widgets/section_failed.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../auth/presentation/keeps_draft.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../community/presentation/widgets/content_menu.dart' show morePath;
import '../../../friend/presentation/friend_labels.dart' show peoplePath;
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../domain/entities/todo.dart';
import '../../todo_providers.dart';
import '../providers/todo_data_providers.dart';
import '../todo_dates.dart';
import '../todo_labels.dart';
import '../widgets/todo_calendar.dart';
import '../widgets/todo_list.dart';
import '../widgets/todo_sheet.dart';

/// 적고 있는 한 줄. [categoryId]가 null이면 적는 칸을 열지 않았다.
typedef _Draft = ({String? day, String? categoryId, String text});

/// 날짜별 할 일. [day]가 없거나 날짜가 아니면 오늘이다.
class TodosPage extends ConsumerStatefulWidget {
  const TodosPage({super.key, this.day});

  final String? day;

  @override
  ConsumerState<TodosPage> createState() => _TodosPageState();
}

class _TodosPageState extends ConsumerState<TodosPage> with KeepsDraft<TodosPage, _Draft> {
  /// 고른 날. 오늘이면 null이라 자정을 넘기면 함께 바뀐다.
  late String? _picked = isTodoDay(widget.day) && widget.day != seoulToday() ? widget.day : null;
  bool _isOpen = false;

  final _text = TextEditingController();
  final _focus = FocusNode();
  final _inputKey = GlobalKey();
  String? _writingIn;

  /// 적는 칸이 보이는 분류. 비어 있는 날에는 적기 전에도 첫 칸이 열려 있다.
  String? _inputIn;

  /// 보내고 있는 글. 보내다 로그인이 풀리면 적던 글로 남긴다.
  String _sending = '';

  String get _day => _picked ?? seoulToday();

  @override
  String get draftName => 'todo';

  @override
  _Draft get draft => (day: _picked, categoryId: _writingIn, text: _text.text.isEmpty ? _sending : _text.text);

  @override
  set draft(_Draft kept) {
    if (kept.text.isEmpty) return;
    _picked = kept.day;
    _writingIn = kept.categoryId;
    _text.text = kept.text;
  }

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocus);
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _go(String day) {
    // 적던 글은 적던 날에 넣고 옮겨 간다
    _finish();
    _focus.unfocus();
    setState(() => _picked = day == seoulToday() ? null : day);
  }

  Future<void> _refresh() async {
    ref.invalidate(todoCountsProvider);
    ref.invalidate(todoDayProvider(_day));
    // 까닭은 화면이 보여 준다
    await ref.read(todoDayProvider(_day).future).then<void>((_) {}, onError: (_) {});
  }

  // 적는 칸을 벗어나면 적던 것을 넣고 칸을 닫는다
  void _onFocus() {
    if (!mounted) return;
    _focus.hasFocus ? setState(() => _writingIn ??= _inputIn) : _finish();
  }

  void _finish() {
    if (_writingIn == null) return;
    final categoryId = _writingIn!, content = _take();
    setState(() => _writingIn = null);
    if (content.isNotEmpty) _add(categoryId, content);
  }

  /// 적은 글을 꺼내고 칸을 비운다.
  String _take() {
    final content = _text.text.trim();
    _text.clear();
    return content;
  }

  /// 분류 옆의 더하기. 다른 분류에 적던 것이 있으면 넣고 옮겨 간다.
  void _write(TodoCategory category) {
    AppHaptics.select();
    if (_writingIn != category.id) {
      _finish();
      setState(() => _writingIn = category.id);
    }
    // 칸이 그려진 뒤에 자판을 올린다
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  /// 자판의 완료. 적은 것이 있으면 넣고 이어서 적게 두고, 없으면 자판을 내린다.
  void _submit(String categoryId) {
    final content = _take();
    if (content.isEmpty) return _focus.unfocus();
    _writingIn = categoryId;
    _add(categoryId, content);
  }

  Future<void> _add(String categoryId, String content) async {
    final day = _day;
    _sending = content;
    final ok = await attempt(
      context,
      () => ref
          .read(todoDayProvider(day).notifier)
          .run(
            () => ref.read(todoRepositoryProvider).create((
              content: content,
              categoryId: categoryId,
              date: day,
              repeatDays: const {},
            )),
          ),
    );
    if (!mounted) return;
    if (_sending == content) _sending = '';
    if (ok) {
      AppHaptics.light();
      _revealInput();
    } else if (_text.text.isEmpty) {
      // 저장하지 못했으면 적은 글을 돌려준다. 그새 다른 것을 적었으면 그대로 둔다
      _text.text = content;
      setState(() => _writingIn = categoryId);
    }
  }

  /// 한 줄이 늘어 아래로 밀린 적는 칸이 자판에 가리지 않게 한다.
  void _revealInput() => WidgetsBinding.instance.addPostFrameCallback((_) {
    final input = _inputKey.currentContext;
    if (!mounted || input == null || !_focus.hasFocus) return;
    Scrollable.ensureVisible(
      input,
      alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      duration: AppMotion.of(context, AppMotion.fast),
    );
  });

  @override
  Widget build(BuildContext context) {
    final day = _day, today = seoulToday();
    final async = ref.watch(todoDayProvider(day));
    final value = currentOf(async);
    final count = value?.count;
    return RefetchOnReturn(
      path: '/todos',
      onReturn: () {
        // 자정을 넘겼으면 오늘이 바뀐다
        setState(() {});
        _refresh();
      },
      child: BackScaffold(
        title: '할 일',
        actions: [
          IconButton(
            tooltip: '친구의 할 일',
            onPressed: () => context.push('/todos/friends'),
            icon: const LineIcon(peoplePath),
          ),
          Padding(
            padding: const EdgeInsets.only(right: AppSpace.s8),
            child: IconButton(
              tooltip: '분류 고치기',
              onPressed: () => context.push('/todos/categories'),
              icon: const LineIcon(morePath, size: 20),
            ),
          ),
        ],
        body: AppRefreshView(
          onRefresh: _refresh,
          slivers: [
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Head(
                    day: day,
                    today: today,
                    count: count,
                    isOpen: _isOpen,
                    onToday: () => _go(today),
                    hasFailed: value == null && async.hasError && !async.isLoading,
                  ),
                  TodoCalendar(
                    day: day,
                    today: today,
                    count: count,
                    isOpen: _isOpen,
                    onOpen: (open) => setState(() => _isOpen = open),
                    onPick: _go,
                  ),
                  if (value != null)
                    ..._list(value, day, today)
                  else if (async.hasError && !async.isLoading)
                    Padding(
                      padding: const EdgeInsets.all(AppSpace.s20),
                      child: SectionFailed('할 일을 불러오지 못했어요. ${errorMessageOf(async.error!)}', onRetry: _refresh),
                    )
                  else
                    const _Waiting(),
                  const SizedBox(height: AppSpace.s40),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _list(TodoDay value, String day, String today) {
    final isEmpty = value.count.total == 0;
    // 비어 있는 날은 바로 적을 수 있게 첫 칸을 열어 둔다
    final writingIn = _writingIn ?? (isEmpty && value.meets.isEmpty ? value.groups.firstOrNull?.category.id : null);
    _inputIn = writingIn;
    return [
      TodoList(
        value: value,
        writingIn: writingIn,
        input: writingIn == null
            ? const SizedBox.shrink()
            : _TodoInput(
                key: _inputKey,
                controller: _text,
                focusNode: _focus,
                label: [
                  for (final (:category, todos: _) in value.groups)
                    if (category.id == writingIn) '${category.name}에 더할 할 일',
                ].join(),
                onSubmit: () => _submit(writingIn),
              ),
        onWrite: _write,
        onToggle: (todo) => toggleTodo(context, ref, day, todo),
        onOpen: (todo, category) => showTodoSheet(
          context,
          todo: todo,
          category: category,
          categories: [for (final group in value.groups) group.category],
          day: day,
          today: today,
          onGo: (day) {
            if (mounted) _go(day);
          },
        ),
      ),
      if (isEmpty && value.showsDeadlines && !value.connected) ...[
        const SizedBox(height: AppSpace.s24),
        const SectionGap(),
        AppRow(
          label: '과제 마감도 함께 볼까요?',
          description: keepWords('집현캠퍼스를 연결하면 마감일에 넣어 드려요'),
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s16),
          onTap: () => context.push('/courses/connect'),
        ),
      ],
    ];
  }
}

/// 언제의 할 일이 몇 개 남았는지. 한 달을 펼치면 그 달에 한 수도 보인다.
class _Head extends ConsumerWidget {
  const _Head({
    required this.day,
    required this.today,
    required this.count,
    required this.isOpen,
    required this.onToday,
    required this.hasFailed,
  });

  final String day;
  final String today;
  final TodoCount? count;
  final bool isOpen;
  final VoidCallback onToday;
  final bool hasFailed;

  String _whenText(WidgetRef ref) {
    if (!isOpen) return '${yearPrefix(day, today)}${fullDayName(day)}';
    final month = monthOf(day);
    final counts = {...?ref.watch(todoCountsProvider(month)).value, day: ?count};
    final done = counts.values.fold(0, (sum, it) => sum + it.done);
    return [
      monthName(day, today),
      if (done > 0) '${month == monthOf(today) ? '이번 달에' : '이 달에'} $done개를 했어요',
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    liveRegion: true,
                    child: Text(keepWords(_whenText(ref)), style: textTheme.bodyMedium),
                  ),
                ),
                if (day != today)
                  TextButton(
                    onPressed: () {
                      AppHaptics.select();
                      onToday();
                    },
                    child: Text(
                      '오늘로',
                      style: textTheme.bodyMedium?.copyWith(color: context.colors.fgBrand, fontWeight: AppFont.bold),
                    ),
                  ),
              ],
            ),
          ),
          _title(context, textTheme.headlineMedium),
        ],
      ),
    );
  }

  Widget _title(BuildContext context, TextStyle? style) {
    if (hasFailed) return Text('할 일', style: style);
    final count = this.count;
    if (count == null) {
      return Skeleton(height: MediaQuery.textScalerOf(context).scale(style!.fontSize!) * style.height!, width: 200);
    }
    if (count.total == 0) return Text(keepWords(day == today ? '오늘은 뭐부터 할까요?' : '이 날의 할 일을 적어 보세요'), style: style);
    final left = count.total - count.done;
    if (left == 0) return Text(keepWords('할 일을 모두 했어요'), style: style);
    return Text.rich(
      TextSpan(
        children: [
          const TextSpan(text: '할 일이 '),
          TextSpan(
            text: keepWords('$left개'),
            style: TextStyle(color: context.colors.fgBrand),
          ),
          TextSpan(text: keepWords(' 남았어요')),
        ],
      ),
      style: style,
    );
  }
}

/// 한 줄을 적는 칸. 자판의 완료를 누르면 넣고 이어서 적는다.
class _TodoInput extends StatelessWidget {
  const _TodoInput({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.label,
    required this.onSubmit,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String label;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final style = Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: AppFont.regular);
    return Semantics(
      label: label,
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        maxLength: maxTodoContent,
        autocorrect: false,
        textInputAction: TextInputAction.done,
        // 기본 동작은 자판을 내린다. 이어서 적게 그대로 둔다
        onEditingComplete: onSubmit,
        onTapOutside: (_) => focusNode.unfocus(),
        // 새 줄이 더해져도 칸 아래가 조금 남게 한다
        scrollPadding: const EdgeInsets.all(AppSpace.s40),
        style: style,
        decoration: InputDecoration(
          hintText: '할 일을 적어 보세요',
          hintStyle: style?.copyWith(color: colors.fgSubtle),
          counterText: '',
          isDense: true,
          constraints: const BoxConstraints(minHeight: 48),
          contentPadding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
          enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: colors.strokeWeak, width: 2)),
          focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: colors.fgNeutral, width: 2)),
        ),
      ),
    );
  }
}

class _Waiting extends StatelessWidget {
  const _Waiting();

  @override
  Widget build(BuildContext context) => Semantics(
    label: '불러오고 있어요',
    child: Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s14, AppSpace.s20, 0),
      child: Column(
        spacing: AppSpace.s20,
        children: [
          const SkeletonLine(.25, height: 18),
          for (final portion in const [.6, .45, .55])
            Row(
              spacing: AppSpace.s12,
              children: [
                const Skeleton(width: 26, height: 26, radius: AppRadius.r2),
                Expanded(child: SkeletonLine(portion)),
              ],
            ),
        ],
      ),
    ),
  );
}
