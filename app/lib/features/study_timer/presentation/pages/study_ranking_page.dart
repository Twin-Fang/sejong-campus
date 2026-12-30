import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_size.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_line_tabs.dart';
import '../../../../core/widgets/app_refresh_view.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/refetch_on_return.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../auth/domain/entities/avatar.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../auth/presentation/widgets/avatar_image.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../community/presentation/widgets/choice_sheet.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../domain/entities/study_timer.dart';
import '../../study_timer_providers.dart';
import '../providers/study_timer_provider.dart';
import '../study_timer_labels.dart';
import '../widgets/study_group_board.dart';
import '../widgets/study_podium.dart';
import '../widgets/study_rank_parts.dart';

const _downPath = 'M6 9l6 6 6-6';
const _side = EdgeInsets.symmetric(horizontal: AppSpace.s20);
const _topCount = 3;

/// 공부 순위. 위의 탭에서 기간을, 제목을 눌러 어떤 순위인지를 고른다. 참여하지 않았으면 참여를 안내한다.
class StudyRankingPage extends ConsumerStatefulWidget {
  const StudyRankingPage({super.key});

  @override
  ConsumerState<StudyRankingPage> createState() => _StudyRankingPageState();
}

class _StudyRankingPageState extends ConsumerState<StudyRankingPage> {
  var _period = StudyPeriod.day;
  var _board = StudyBoard.friend;
  bool _busy = false;

  StudyRankingKey get _key => (period: _period, scope: _board.scope!);
  ({StudyPeriod period, StudyGroupBy by}) get _groupKey => (period: _period, by: _board.by!);

  void _refresh() {
    ref.invalidate(studyRankingProvider);
    ref.invalidate(studyGroupRankingProvider);
  }

  Future<void> _pull() async {
    _refresh();
    final shown = _board.by == null
        ? ref.read(studyRankingProvider(_key).future)
        : ref.read(studyGroupRankingProvider(_groupKey).future);
    await shown.then<void>((_) {}, onError: (_) {});
  }

  /// 참여하거나 그만두고, 바뀐 순위를 받을 때까지 기다린다.
  Future<void> _change(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    await attempt(context, () async {
      await action();
      _refresh();
      await ref.read(studyRankingProvider(todayFriends).future);
    });
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _leave() async {
    final confirmed = await showConfirmDialog(
      context,
      title: '순위 참여를 그만둘까요?',
      message: '공부 기록은 그대로 남아요.',
      confirmLabel: '그만두기',
    );
    if (confirmed && mounted) await _change(ref.read(studyTimerRepositoryProvider).leave);
  }

  Future<void> _choose(StudyRanking mine) async {
    final picked = await showChoiceSheet<StudyBoard>(
      context,
      title: '어떤 순위를 볼까요?',
      selected: _board,
      choices: [
        for (final board in StudyBoard.values)
          if (board.nameFor(mine) case final name?)
            (value: board, label: name, detail: board.by == null ? null : '한 사람 평균 시간으로 ${board.by!.asObject} 견줘요'),
      ],
    );
    if (picked != null && mounted) setState(() => _board = picked);
  }

  Future<void> _start() async {
    if (!await attempt(context, ref.read(studyTimerProvider.notifier).start) || !mounted) return;
    context.canPop() ? context.pop() : context.go(studyTimerPath);
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(studyRankingProvider(todayFriends)), mine = currentOf(async);
    // 여기서 공부를 시작할 수 있게 타이머를 살려 둔다
    ref.watch(studyTimerProvider.notifier);
    return RefetchOnReturn(
      path: studyRankingPath,
      onReturn: _refresh,
      child: BackScaffold(
        title: '공부 순위',
        body: mine == null
            ? async.hasError && !async.isLoading
                  ? _failed(async.error!)
                  : const SkeletonList(row: SkeletonRow(leading: 36))
            : mine.isJoined
            ? _joined(mine)
            : _invitation(),
      ),
    );
  }

  Widget _failed(Object error) => MessageView.error(error, title: '순위를 불러오지 못했어요', onRetry: _refresh);

  ProfileFace get _myFace => currentOf(ref.watch(meProvider))?.avatar ?? gateFace;

  Widget _invitation() => _Hero(
    art: StudyTrio(mine: _myFace),
    title: '순위에 참여할까요?',
    message: '이름, 학과, 학년, 학번 앞 두 자리, 공부한 시간이 순위에 보여요. 언제든 그만둘 수 있어요.',
    buttonLabel: '참여하기',
    onPressed: _busy ? null : () => _change(ref.read(studyTimerRepositoryProvider).join),
  );

  Widget _joined(StudyRanking mine) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: _side,
          child: AppLineTabs(
            options: [for (final period in StudyPeriod.values) (period, period.label)],
            selected: _period,
            onSelect: (period) => setState(() => _period = period),
          ),
        ),
        const SizedBox(height: AppSpace.s8),
        Align(
          alignment: Alignment.centerLeft,
          child: Semantics(
            button: true,
            hint: '다른 순위를 골라요',
            child: InkWell(
              onTap: () => _choose(mine),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: _side,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: AppSpace.s4,
                    children: [
                      Flexible(
                        child: Text(keepWords('${_board.nameFor(mine) ?? '학생'} 순위'), style: textTheme.titleLarge),
                      ),
                      const LineIcon(_downPath, size: AppSpace.s20),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        Expanded(child: _board.by == null ? _students() : _groups()),
      ],
    );
  }

  /// 받는 중이면 뼈대, 받지 못했으면 까닭을 보인다.
  Widget _loaded<T>(AsyncValue<T> async, Widget Function(T value) builder) {
    final value = currentOf(async);
    if (value != null) return builder(value);
    return async.hasError && !async.isLoading
        ? _failed(async.error!)
        : const SkeletonList(row: SkeletonRow(leading: 36));
  }

  Widget _students() => _loaded(ref.watch(studyRankingProvider(_key)), (ranking) {
    final entries = ranking.entries, isFriend = _board == StudyBoard.friend;
    if (entries.isEmpty) return _empty('첫 기록을 남겨 보세요');
    final rest = entries.skip(_topCount);
    return _list([
      StudyPodium([...entries.take(_topCount)], showsAbout: !isFriend),
      _MyLine(
        label: '내 순위',
        rank: ranking.me?.rank,
        text: studyTime(ranking.me?.seconds ?? 0),
        emptyText: ranking.isExcluded ? '지금은 보이지 않아요' : '아직 0분이에요',
      ),
      const SectionGap(),
      if (rest.isNotEmpty)
        StudyRankRows([for (final entry in rest) StudyRankRow.student(entry, showsAbout: !isFriend)]),
      if (isFriend && entries.length < _topCount) const StudyFindFriends(),
    ]);
  });

  Widget _groups() => _loaded(ref.watch(studyGroupRankingProvider(_groupKey)), (ranking) {
    final entries = ranking.entries, mine = ranking.mine, by = _board.by!;
    if (entries.isEmpty) {
      return _empty(
        mine == null ? '첫 순위를 기다리고 있어요' : '우리 ${by.asObject} 첫 순위에 올려 보세요',
        '${ranking.requiredCount}명이 공부하면 순위에 올라가요',
      );
    }
    final short = mine != null && mine.rank == null
        ? StudyGroupShort(by: by, mine: mine, requiredCount: ranking.requiredCount)
        : null;
    return _list([
      Padding(
        padding: _side,
        child: Text(keepWords('공부한 학생의 한 사람 평균 시간이에요'), style: Theme.of(context).textTheme.bodyMedium),
      ),
      if (by == StudyGroupBy.major) ...[
        StudyMajorTops(entries.take(_topCount)),
        if (short != null)
          short
        else if (mine != null)
          _MyLine(label: '우리 학과', rank: mine.rank, text: studyTime(mine.averageSeconds)),
      ] else ...[
        StudyGradeBars(entries),
        ?short,
      ],
      const SectionGap(),
      if (by == StudyGroupBy.major && entries.length > _topCount) StudyMajorRows(entries.skip(_topCount)),
    ]);
  });

  Widget _list(List<Widget> children) => AppRefreshView.list(
    onRefresh: _pull,
    padding: const EdgeInsets.only(bottom: AppSpace.s20),
    children: [
      ...children,
      Padding(
        padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s12, AppSpace.s20, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(keepWords('하루는 새벽 5시에 바뀌어요'), style: Theme.of(context).textTheme.bodyMedium),
            _leaveButton,
          ],
        ),
      ),
    ],
  );

  Widget get _leaveButton => AppLinkButton(label: '순위 참여 그만두기', onPressed: _busy ? null : _leave);

  Widget _empty(String title, [String? message]) => _Hero(
    art: AvatarImage(_myFace, size: AppSize.avatarLarge, hasBorder: false),
    title: title,
    message: message,
    buttonLabel: '공부 시작하기',
    onPressed: _start,
    // 모두 비어 있어도 그만둘 수 있어야 한다
    below: _leaveButton,
  );
}

/// 내 순위나 우리 학과의 순위 한 줄. [rank]가 없으면 [emptyText]만 보인다.
class _MyLine extends StatelessWidget {
  const _MyLine({required this.label, required this.rank, required this.text, this.emptyText = ''});

  final String label;
  final int? rank;
  final String text;
  final String emptyText;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s12, AppSpace.s20, AppSpace.s16),
      child: MergeSemantics(
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpace.s12,
          children: [
            Text(label, style: textTheme.bodyMedium),
            Text.rich(
              TextSpan(
                children: rank == null
                    ? [TextSpan(text: emptyText)]
                    : [
                        TextSpan(
                          text: '$rank위',
                          style: TextStyle(color: context.colors.fgBrand),
                        ),
                        TextSpan(text: keepWords(' · $text')),
                      ],
              ),
              style: textTheme.titleLarge?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ],
        ),
      ),
    );
  }
}

/// 가운데의 그림과 글, 화면 아래의 버튼.
class _Hero extends StatelessWidget {
  const _Hero({
    required this.art,
    required this.title,
    required this.buttonLabel,
    required this.onPressed,
    this.message,
    this.below,
  });

  final Widget art;
  final String title;
  final String? message;
  final String buttonLabel;
  final VoidCallback? onPressed;
  final Widget? below;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Center(
            // 글자를 크게 쓰면 안에서 스크롤한다
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s32, vertical: AppSpace.s20),
              child: Column(
                children: [
                  art,
                  const SizedBox(height: AppSpace.s20),
                  Text(keepWords(title), textAlign: TextAlign.center, style: textTheme.titleLarge),
                  if (message case final message?) ...[
                    const SizedBox(height: AppSpace.s8),
                    Text(keepWords(message), textAlign: TextAlign.center, style: textTheme.bodyMedium),
                  ],
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s12),
          child: AppButton(label: buttonLabel, onPressed: onPressed),
        ),
        ?below,
      ],
    );
  }
}
