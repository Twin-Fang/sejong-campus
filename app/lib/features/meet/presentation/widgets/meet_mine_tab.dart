import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../domain/entities/meet.dart';
import 'meet_grid.dart';

const _rowHeight = 24.0;
const _markSize = 16.0;

/// 내가 되는 시간을 끌어서 칠한다. 칠한 것([slots])은 화면이 갖고 있고 저장하기를 눌러야 저장한다.
class MeetMineTab extends StatelessWidget {
  const MeetMineTab({
    super.key,
    required this.meet,
    required this.slots,
    required this.isDirty,
    required this.isSaving,
    required this.onDraw,
    required this.onDrawEnd,
    required this.onFill,
    required this.onSave,
  });

  final Meet meet;
  final Set<String> slots;

  /// 저장하지 않은 것이 있다.
  final bool isDirty;
  final bool isSaving;
  final void Function(MeetCell from, MeetCell to) onDraw;
  final VoidCallback onDrawEnd;

  /// 통째로 바꾼다.
  final ValueChanged<Set<String>> onFill;
  final ValueChanged<Set<String>> onSave;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final hasClass = meet.busySlots.isNotEmpty;
    final responded = meet.me?.responded ?? false;
    Widget padded(Widget child, {double top = 0, double bottom = 0}) => SliverPadding(
      padding: EdgeInsets.fromLTRB(AppSpace.s20, top, AppSpace.s20, bottom),
      sliver: SliverToBoxAdapter(child: child),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: CustomScrollView(
            slivers: [
              padded(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(keepWords('되는 시간을 칠해 주세요'), style: textTheme.titleLarge),
                    Text(
                      keepWords('화면은 시각이 적힌 곳을 밀면 움직여요.${hasClass ? ' 내 수업은 나만 볼 수 있어요.' : ''}'),
                      style: textTheme.bodyMedium,
                    ),
                  ],
                ),
                top: AppSpace.s16,
                bottom: AppSpace.s12,
              ),
              MeetGrid(
                table: meet.table,
                rowHeight: _rowHeight,
                lookOf: (slot) {
                  final on = slots.contains(slot), isClass = meet.busySlots.contains(slot);
                  return (
                    color: on ? colors.fgBrand : colors.bgNeutralWeak,
                    hatch: !isClass
                        ? null
                        : on
                        ? Color.lerp(colors.fgBrand, colors.bgDefault, .4)
                        : colors.fgPlaceholder,
                    selected: on,
                    label: '${isClass ? '수업, ' : ''}${on ? '돼요' : '고르지 않았어요'}',
                  );
                },
                onTap: (cell) {
                  onDraw(cell, cell);
                  onDrawEnd();
                },
                onDraw: onDraw,
                onDrawEnd: onDrawEnd,
              ),
              padded(
                Wrap(
                  spacing: AppSpace.s14,
                  runSpacing: AppSpace.s4,
                  children: [
                    _Mark('되는 시간', color: colors.fgBrand),
                    if (hasClass) _Mark('내 수업', color: colors.bgNeutralWeak, hatched: true),
                  ],
                ),
                top: AppSpace.s12,
              ),
              padded(
                Wrap(
                  spacing: AppSpace.s16,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    AppButton(
                      label: hasClass ? '수업 빼고 모두 칠하기' : '모두 칠하기',
                      neutral: true,
                      compact: true,
                      onPressed: () => onFill({...meet.table.slots}.difference(meet.busySlots)),
                    ),
                    if (!responded && !isDirty)
                      AppLinkButton(label: '되는 시간이 없어요', onPressed: isSaving ? null : () => onSave(const {})),
                  ],
                ),
                top: AppSpace.s12,
                bottom: AppSpace.s16,
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s12, AppSpace.s20, AppSpace.s12),
          child: AppButton(
            label: isDirty
                ? '내 시간 저장하기'
                : responded
                ? '저장했어요'
                : '되는 시간을 칠해 주세요',
            onPressed: isDirty && !isSaving ? () => onSave(slots) : null,
          ),
        ),
      ],
    );
  }
}

/// 칸의 색이 무슨 뜻인지.
class _Mark extends StatelessWidget {
  const _Mark(this.label, {required this.color, this.hatched = false});

  final String label;
  final Color color;
  final bool hatched;

  @override
  Widget build(BuildContext context) {
    final box = ColoredBox(color: color, child: const SizedBox.expand());
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpace.s6,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.r1),
          child: SizedBox.square(
            dimension: _markSize,
            child: hatched
                ? CustomPaint(foregroundPainter: MeetHatchPainter(context.colors.fgPlaceholder), child: box)
                : box,
          ),
        ),
        Text(label, style: Theme.of(context).textTheme.bodyMedium),
      ],
    );
  }
}
