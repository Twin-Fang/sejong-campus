import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/format.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/links/open_link.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../domain/entities/mission.dart';
import '../../me_providers.dart';
import '../providers/me_data_providers.dart';
import '../providers/me_open_provider.dart';
import 'me_view.dart';

const _checkPath = 'M5 12.5l4.5 4.5L19 7.5';
const _day = 36.0;
const _link = 4.0;
const _rowLeast = 72.0;
const _shownDays = 7;

/// 연속 출석, 오늘의 미션, 처음 한 번, 이벤트. 받을 수 있는 것은 "받기"를 눌러야 들어온다.
class MissionView extends ConsumerWidget {
  const MissionView({super.key, required this.board, required this.onClaim});

  final MissionBoard board;

  /// 받는 중에는 null이다.
  final ValueChanged<String>? onClaim;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final running = board.events.where((it) => it.state != MissionState.ended && it.state != MissionState.soldOut);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ..._streak(context),
        ..._list(context, '오늘의 미션', '밤 12시에 새로 열려요', board.daily),
        ..._list(context, '처음 한 번', '한 번만 받아요', board.once),
        ..._list(context, '이벤트', running.isEmpty ? '' : '${running.length}개 진행 중', board.events),
        const SizedBox(height: AppSpace.s28),
      ],
    );
  }

  List<Widget> _title(BuildContext context, String title, String note) {
    final textTheme = Theme.of(context).textTheme;
    return [
      const SizedBox(height: AppSpace.s28),
      MergeSemantics(
        // 큰 글자에서는 설명이 제목 아래로 간다
        child: OverflowBar(
          alignment: MainAxisAlignment.spaceBetween,
          children: [
            Semantics(header: true, child: Text(title, style: textTheme.titleLarge)),
            Text(note, style: textTheme.bodyMedium),
          ],
        ),
      ),
    ];
  }

  List<Widget> _streak(BuildContext context) {
    final cycleDay = board.cycleDay;
    final next = board.milestones.where((it) => it.day > cycleDay).firstOrNull;
    final ready = board.milestones.any((it) => it.state == MissionState.ready);
    final first = cycleDay > 4 ? cycleDay - 4 : 1;
    return [
      ..._title(context, '연속 출석', '${board.streakDays}일째'),
      const SizedBox(height: AppSpace.s8),
      Semantics(
        container: true,
        child: Text(
          keepWords(
            ready
                ? '$cycleDay일을 채웠어요. 보상을 받아 보세요.'
                : next != null
                ? '${next.day - cycleDay}일 더 들어오면 ${commaText(next.amount)} 크레딧을 받아요.'
                : '내일도 들어오면 연속 출석이 이어져요.',
          ),
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: context.colors.fgMuted),
        ),
      ),
      const SizedBox(height: AppSpace.s16),
      Semantics(
        container: true,
        label: '연속 출석 ${board.streakDays}일째',
        excludeSemantics: true,
        child: Row(children: [for (var day = first; day < first + _shownDays; day++) _dayCell(context, day, first)]),
      ),
    ];
  }

  Widget _dayCell(BuildContext context, int day, int first) {
    final colors = context.colors;
    final goal = board.milestones.where((it) => it.day == day).firstOrNull;
    final on = day <= board.cycleDay;
    final today = day == board.cycleDay;
    Widget line(bool shown, bool filled) => Expanded(
      child: Container(
        height: _link,
        color: !shown ? Colors.transparent : (filled ? colors.fgBrand : colors.bgNeutralWeak),
      ),
    );
    final text = Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: AppFont.s13);
    return Expanded(
      child: Column(
        spacing: AppSpace.s6,
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              Row(children: [line(day > first, on), line(day < first + _shownDays - 1, day < board.cycleDay)]),
              Container(
                width: _day,
                height: _day,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: on ? colors.fgBrand : (goal == null ? colors.bgNeutralWeak : colors.bgDefault),
                  border: !on && goal != null ? Border.all(color: colors.fgBrand, width: 2) : null,
                ),
                child: on
                    ? const LineIcon(_checkPath, size: AppSpace.s20, color: AppColors.onSolid)
                    : goal == null
                    ? null
                    : FittedBox(
                        child: Text(
                          '+${goal.amount}',
                          style: text?.copyWith(color: colors.fgBrand, fontWeight: AppFont.extraBold),
                        ),
                      ),
              ),
            ],
          ),
          FittedBox(
            child: Text(
              today ? '오늘' : '$day일',
              style: today ? text?.copyWith(color: colors.fgNeutral, fontWeight: AppFont.extraBold) : text,
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _list(BuildContext context, String title, String note, List<Mission> missions) {
    if (missions.isEmpty) return const [];
    return [
      ..._title(context, title, note),
      const SizedBox(height: AppSpace.s8),
      for (final (index, mission) in missions.indexed) ...[
        if (index > 0) Divider(height: 1, color: context.colors.strokeWeak),
        // method는 이벤트에만 있다
        if (mission.method == null)
          _MissionRow(key: ValueKey(mission.id), mission: mission, onClaim: onClaim)
        else
          _EventRow(key: ValueKey(mission.id), mission: mission, onClaim: onClaim),
      ],
    ];
  }
}

/// 매일 하거나 처음 한 번 하는 미션 한 줄.
class _MissionRow extends ConsumerWidget {
  const _MissionRow({super.key, required this.mission, required this.onClaim});

  final Mission mission;
  final ValueChanged<String>? onClaim;

  // 아직 하지 않은 미션을 하러 간다. 하고 돌아오면 받을 수 있게 다시 받는다
  VoidCallback? _go(BuildContext context, WidgetRef ref) {
    VoidCallback open(String path) => () async {
      await context.push(path);
      if (context.mounted) ref.invalidate(missionsProvider);
    };
    return switch (mission.id) {
      'ask' => open('/search'),
      'save' => open('/notices'),
      'timetable' => open('/timetable'),
      'review' => open('/reviews/write'),
      'courses' => open('/courses'),
      'friend' => open('/friends'),
      'feed' => () => context.go('/community?tab=feed'),
      'board' => () => context.go('/community?tab=boards'),
      'chat' => open('/chat'),
      'club' => open('/clubs'),
      'profile' => () {
        ref.read(meOpenProvider.notifier).view(MeView.profile);
        context.go('/me');
      },
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final go = mission.state == MissionState.todo ? _go(context, ref) : null;
    return _RowLayout(
      mission: mission,
      onClaim: onClaim,
      todo: go == null ? const SizedBox.shrink() : _RowButton(mission: mission, label: '하러 가기', onPressed: go),
    );
  }
}

/// 이벤트 한 줄. 현장에서 받은 코드를 넣거나 링크를 열면 받을 수 있다.
class _EventRow extends ConsumerStatefulWidget {
  const _EventRow({super.key, required this.mission, required this.onClaim});

  final Mission mission;
  final ValueChanged<String>? onClaim;

  @override
  ConsumerState<_EventRow> createState() => _EventRowState();
}

class _EventRowState extends ConsumerState<_EventRow> {
  final _code = TextEditingController();
  bool _open = false;
  bool _busy = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _openLink() async {
    if (_busy) return;
    setState(() => _busy = true);
    // 우리 앱의 화면을 여는 링크면 이 화면이 닫힐 수 있어, 닫혀도 참여를 남기게 먼저 꺼내 둔다
    final container = ProviderScope.containerOf(context, listen: false);
    try {
      if (await openLink(context, widget.mission.url ?? '')) {
        await container.read(meRepositoryProvider).openMissionLink(widget.mission.id);
        container.invalidate(missionsProvider);
      }
    } catch (error) {
      if (mounted) showErrorNotice(context, errorMessageOf(error));
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _sendCode() async {
    if (_busy) return;
    final code = _code.text.trim();
    if (code.isEmpty) return showErrorNotice(context, '코드를 적어 주세요.');
    setState(() => _busy = true);
    try {
      await ref.read(meRepositoryProvider).enterMissionCode(widget.mission.id, code);
      if (!mounted) return;
      showNotice(context, '확인했어요. 받기를 눌러 주세요.');
      ref.invalidate(missionsProvider);
      setState(() {
        _open = false;
        _busy = false;
      });
    } catch (error) {
      if (!mounted) return;
      showErrorNotice(context, errorMessageOf(error));
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final mission = widget.mission;
    return _RowLayout(
      mission: mission,
      onClaim: widget.onClaim,
      todo: mission.method == 'CODE'
          ? _RowButton(mission: mission, label: '코드 넣기', onPressed: () => setState(() => _open = !_open))
          : _RowButton(mission: mission, label: '링크 열기', onPressed: _busy ? null : _openLink),
      below: _open && mission.state == MissionState.todo
          ? Row(
              spacing: AppSpace.s8,
              children: [
                Expanded(
                  child: MergeSemantics(
                    child: Semantics(
                      label: '행사 코드',
                      child: AppTextField(
                        hint: '현장에서 받은 코드',
                        controller: _code,
                        maxLength: 20,
                        autofocus: true,
                        onSubmitted: (_) => _sendCode(),
                      ),
                    ),
                  ),
                ),
                _RowButton(mission: mission, label: '넣기', onPressed: _busy ? null : _sendCode, ready: true),
              ],
            )
          : null,
    );
  }
}

/// 미션과 이벤트가 함께 쓰는 줄. [todo]는 아직 하지 않았을 때의 버튼이고 [below]는 줄 아래에 펴는 칸이다.
class _RowLayout extends StatelessWidget {
  const _RowLayout({required this.mission, required this.onClaim, required this.todo, this.below});

  final Mission mission;
  final ValueChanged<String>? onClaim;
  final Widget todo;
  final Widget? below;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.colors;
    final over = const {MissionState.claimed, MissionState.ended, MissionState.soldOut}.contains(mission.state);
    final endsAt = mission.state == MissionState.ended ? null : mission.endsAt?.toUtc().add(const Duration(hours: 9));
    final detail = [
      if (mission.description.isNotEmpty) mission.description,
      if (endsAt != null) '${endsAt.month}월 ${endsAt.day}일까지',
      '+${commaText(mission.amount)}',
    ].join(' · ');
    final texts = MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(mission.title, style: textTheme.bodyLarge?.copyWith(color: over ? colors.fgSubtle : null)),
          Text(keepWords(detail), style: textTheme.bodyMedium),
        ],
      ),
    );
    // 큰 글자에서는 옆에 두면 글이 한두 글자씩 끊겨 버튼을 아래에 둔다
    final row = MediaQuery.textScalerOf(context).scale(1) > 1.3
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.s8,
            children: [
              texts,
              Align(alignment: Alignment.centerLeft, child: _action(context)),
            ],
          )
        : Row(
            spacing: AppSpace.s12,
            children: [
              Expanded(child: texts),
              _action(context),
            ],
          );
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: _rowLeast),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
        child: Column(
          spacing: AppSpace.s8,
          children: [
            // 버튼이 없는 줄은 화면 낭독기가 끝난 상태까지 한 번에 읽는다
            if (over) MergeSemantics(child: row) else row,
            ?below,
          ],
        ),
      ),
    );
  }

  Widget _action(BuildContext context) {
    final done = Theme.of(context).textTheme.bodyMedium?.copyWith(color: context.colors.fgSubtle);
    final claim = onClaim;
    return switch (mission.state) {
      MissionState.claimed => Text('받았어요', style: done),
      MissionState.ended => Text('끝났어요', style: done),
      MissionState.soldOut => Text('마감됐어요', style: done),
      MissionState.ready => _RowButton(
        mission: mission,
        label: '받기',
        onPressed: claim == null ? null : () => claim(mission.id),
        ready: true,
      ),
      MissionState.todo => todo,
    };
  }
}

class _RowButton extends StatelessWidget {
  const _RowButton({required this.mission, required this.label, required this.onPressed, this.ready = false});

  final Mission mission;
  final String label;
  final VoidCallback? onPressed;
  final bool ready;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        minimumSize: const Size(80, 40),
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s14),
        textStyle: const TextStyle(fontSize: AppFont.s15, fontWeight: AppFont.bold),
        backgroundColor: ready ? colors.bgBrandWeak : colors.bgNeutralWeak,
        foregroundColor: ready ? colors.fgBrand : colors.fgNeutral,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.r3)),
      ),
      // 같은 이름의 버튼이 여럿이라 화면 낭독기에는 어느 미션인지도 읽어 준다
      child: Text(label, semanticsLabel: '${mission.title} $label'),
    );
  }
}
