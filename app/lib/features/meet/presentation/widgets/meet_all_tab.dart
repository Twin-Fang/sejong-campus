import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../auth/presentation/widgets/avatar_image.dart';
import '../../domain/entities/meet.dart';
import '../../meet_providers.dart';
import '../meet_labels.dart';
import 'meet_grid.dart';

// 표를 한눈에 보이려고 화면에 맞춰 줄이되, 이보다 낮으면 누르기 어렵다
const _minRow = 18.0;
const _maxRow = 24.0;
// 추천 시간, 제목, 요일 줄의 높이
const _gridExtra = 200.0;
const _faceSize = 36.0;
const _personHeight = 48.0;
// 고르기 전이거나 안 되는 사람의 얼굴
const _dimmed = .4;
// 아래의 추천 시간과 고른 시간이 표를 다 가리지 않게 한다
const _panelMost = .42;

/// 모두가 되는 시간의 표와 추천 시간. 만든 사람은 추천이 아닌 시간도 골라 정한다.
class MeetAllTab extends ConsumerStatefulWidget {
  const MeetAllTab({super.key, required this.meet, required this.onRefresh});

  final Meet meet;
  final Future<void> Function() onRefresh;

  @override
  ConsumerState<MeetAllTab> createState() => _MeetAllTabState();
}

class _MeetAllTabState extends ConsumerState<MeetAllTab> {
  MeetTime? _chosen;

  /// 이 사람의 시간만 본다. null이면 모두의 시간이다.
  String? _focusedId;
  bool _busy = false;

  Meet get _meet => widget.meet;

  /// 고르기 전에는 첫 추천 시간을 보인다. 만든 사람이 표를 고쳐 고른 시간이 빠졌을 때도 같다.
  MeetTime? get _time => switch (_chosen) {
    final chosen? when _meet.table.contains(chosen) => chosen,
    _ => _meet.recommendations.firstOrNull?.time,
  };

  void _choose(MeetTime time) {
    AppHaptics.select();
    setState(() => _chosen = time);
  }

  /// 한 칸을 누르고 같은 날의 다른 칸을 누르면 그 사이를 모두 고른다.
  void _tap(MeetCell cell) {
    final date = _meet.table.dates[cell.day], start = _meet.table.rows[cell.row];
    final before = _chosen;
    final from =
        before != null && before.date == date && minuteOf(before.endTime) - minuteOf(before.startTime) == slotMinutes
        ? minuteOf(before.startTime)
        : start;
    final (first, last) = from < start ? (from, start) : (start, from);
    _choose((date: date, startTime: timeOf(first), endTime: timeOf(last + slotMinutes)));
  }

  Future<void> _confirm(MeetTime time) async {
    final confirmed = await showConfirmDialog(
      context,
      title: '이 시간으로 정할까요?',
      message: '${meetTimeText(time)}${_meet.participants.length > 1 ? '. 참여한 사람에게 알려요.' : ''}',
      confirmLabel: '정하기',
    );
    if (!confirmed || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref.read(meetRepositoryProvider).confirm(_meet.id, time);
      AppHaptics.success();
      if (mounted) showNotice(context, '약속 시간을 정했어요');
    } catch (error) {
      AppHaptics.error();
      if (mounted) {
        showErrorNotice(context, isMeetStale(error) ? '약속이 바뀌어서 새로 불러왔어요. 시간을 다시 골라 주세요.' : errorMessageOf(error));
      }
    }
    await widget.onRefresh();
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final MeetTable(:rows) = _meet.table;
    return LayoutBuilder(
      builder: (context, constraints) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, space) =>
                  _grid(((space.maxHeight - _gridExtra) / rows.length).clamp(_minRow, _maxRow)),
            ),
          ),
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: constraints.maxHeight * _panelMost),
            child: _panel(),
          ),
        ],
      ),
    );
  }

  Widget _grid(double rowHeight) {
    final total = _meet.participants.length;
    // 보던 사람이 약속에서 나가면 모두의 시간으로 돌아간다
    final focused = _meet.participants.where((one) => one.memberId == _focusedId).firstOrNull;
    final counts = <String, int>{};
    for (final one in focused == null ? _meet.participants : [focused]) {
      for (final slot in one.slots) {
        counts[slot] = (counts[slot] ?? 0) + 1;
      }
    }
    final time = _time;
    final picked = {if (time != null) ...slotsIn(time)};
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(child: _recommendations()),
        MeetGrid(
          table: _meet.table,
          rowHeight: rowHeight,
          picked: time,
          title: keepWords(switch (focused) {
            null => '모두의 시간',
            MeetParticipant(responded: false, :final name) => '$name 님은 아직 고르기 전이에요',
            MeetParticipant(isMe: true) => '내가 되는 시간',
            MeetParticipant(:final name) => '$name 님이 되는 시간',
          }),
          action: focused == null
              ? null
              : AppLinkButton(label: '모두 보기', onPressed: () => setState(() => _focusedId = null)),
          lookOf: (slot) {
            final count = counts[slot] ?? 0;
            return (
              color: count == 0 ? context.colors.bgNeutralWeak : meetHeat(context, focused == null ? count / total : 1),
              hatch: null,
              selected: picked.contains(slot),
              label: focused == null
                  ? countText(count, total)
                  : count > 0
                  ? '돼요'
                  : '고르지 않았어요',
            );
          },
          onTap: _tap,
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s12, AppSpace.s20, AppSpace.s16),
          sliver: SliverToBoxAdapter(
            child: Text(
              keepWords('칸을 누르면 누가 되는지 볼 수 있어요. 한 칸을 더 누르면 그 사이를 모두 골라요.'),
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ),
      ],
    );
  }

  Widget _recommendations() {
    final textTheme = Theme.of(context).textTheme;
    final time = _time;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s4, AppSpace.s20, AppSpace.s6),
          child: Text('추천 시간', style: textTheme.bodyMedium?.copyWith(fontWeight: AppFont.semibold)),
        ),
        if (_meet.recommendations.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
            child: Text(keepWords('두 명 이상 되는 시간이 생기면 추천해 드려요.'), style: textTheme.bodyMedium),
          )
        else
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
            child: Row(
              spacing: AppSpace.s8,
              children: [
                for (final one in _meet.recommendations)
                  _Recommendation(
                    one,
                    total: _meet.participants.length,
                    isSelected: one.time == time,
                    onTap: () => _choose(one.time),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  /// 고른 시간과 사람. 표를 보는 동안 아래에 붙어 있다.
  Widget _panel() {
    final time = _time;
    final isPast = time != null && slotOf(time.date, minuteOf(time.startTime)).compareTo(seoulSlot()) <= 0;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: context.colors.strokeWeak)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s10, AppSpace.s20, 0),
              child: _Chosen(
                time: time,
                participants: _meet.participants,
                focusedId: _focusedId,
                onFocus: (id) {
                  AppHaptics.select();
                  setState(() => _focusedId = id == _focusedId ? null : id);
                },
              ),
            ),
          ),
          if (_meet.isCreator)
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s10, AppSpace.s20, AppSpace.s12),
              child: AppButton(
                label: isPast ? '지난 시간이에요' : '이 시간으로 정하기',
                onPressed: time == null || isPast || _busy ? null : () => _confirm(time),
              ),
            )
          else
            const SizedBox(height: AppSpace.s12),
        ],
      ),
    );
  }
}

class _Recommendation extends StatelessWidget {
  const _Recommendation(this.one, {required this.total, required this.isSelected, required this.onTap});

  final MeetRecommendation one;
  final int total;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final (:date, :startTime, :endTime) = one.time;
    return Semantics(
      button: true,
      selected: isSelected,
      child: Material(
        color: colors.bgNeutralWeak,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.r4),
          side: isSelected ? BorderSide(color: colors.fgNeutral, width: 2) : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s14, vertical: AppSpace.s8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(countText(one.count, total), style: textTheme.labelSmall?.copyWith(color: colors.fgMuted)),
                Text(
                  '${shortDay(date)} $startTime~$endTime',
                  style: textTheme.bodyLarge?.copyWith(fontSize: AppFont.s15, fontWeight: AppFont.bold),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 고른 시간과 되는 사람, 안 되는 사람. 사람을 누르면 그 사람의 시간만 본다.
class _Chosen extends StatelessWidget {
  const _Chosen({required this.time, required this.participants, required this.focusedId, required this.onFocus});

  final MeetTime? time;
  final List<MeetParticipant> participants;
  final String? focusedId;
  final ValueChanged<String> onFocus;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final time = this.time, total = participants.length;
    final range = time == null ? const <String>[] : slotsIn(time);
    final responded = participants.where((one) => one.responded).toList();
    final able = responded.where((one) => one.canMeet(range)).toList();
    final groups = [
      (time == null ? '시간을 고른 사람' : '되는 사람', able, false),
      ('안 되는 사람', responded.where((one) => !able.contains(one)).toList(), true),
      ('고르기 전', participants.where((one) => !one.responded).toList(), true),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (time != null)
          Semantics(
            container: true,
            liveRegion: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(meetTimeText(time), style: textTheme.titleLarge),
                Text(
                  countText(able.length, total),
                  style: textTheme.bodyLarge?.copyWith(color: context.colors.fgBrand, fontWeight: AppFont.bold),
                ),
              ],
            ),
          ),
        for (final (label, people, isDim) in groups)
          if (people.isNotEmpty) ...[
            const SizedBox(height: AppSpace.s8),
            Text.rich(
              TextSpan(
                text: '$label ',
                children: [
                  TextSpan(
                    text: '${people.length}',
                    style: TextStyle(color: context.colors.fgMuted),
                  ),
                ],
              ),
              style: textTheme.bodyLarge?.copyWith(fontWeight: AppFont.bold),
            ),
            for (var index = 0; index < people.length; index += 2)
              Row(
                spacing: AppSpace.s8,
                children: [
                  Expanded(child: _person(context, people[index], isDim)),
                  Expanded(
                    child: index + 1 < people.length ? _person(context, people[index + 1], isDim) : const SizedBox(),
                  ),
                ],
              ),
          ],
      ],
    );
  }

  Widget _person(BuildContext context, MeetParticipant one, bool isDim) {
    final colors = context.colors;
    final isFocused = one.memberId == focusedId;
    return Semantics(
      button: true,
      selected: isFocused,
      child: Material(
        type: MaterialType.transparency,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.r3),
          side: isFocused ? BorderSide(color: colors.fgNeutral, width: 2) : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => onFocus(one.memberId),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: _personHeight),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s6),
              child: Row(
                spacing: AppSpace.s10,
                children: [
                  Opacity(
                    opacity: isDim ? _dimmed : 1,
                    child: AvatarImage(one.avatar, size: _faceSize),
                  ),
                  Expanded(
                    child: Text(
                      one.isMe ? '나' : one.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyLarge
                          ?.copyWith(fontWeight: AppFont.semibold, color: isDim ? colors.fgMuted : colors.fgNeutral),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
