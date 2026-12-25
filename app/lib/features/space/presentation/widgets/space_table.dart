import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../domain/entities/space.dart';
import '../space_labels.dart';

const _checkPath = 'M5 12.5l4.5 4.5L19 7.5';
const _headHeight = 48.0;
const _cellHeight = 44.0;
const _timeWidth = 40.0;
const _roomWidth = 96.0;

/// 빈 시간 표. 방이 위, 시간이 왼쪽이다. 방이 많아 방만 옆으로 밀고 시간은 왼쪽에 남긴다.
class SpaceTable extends StatefulWidget {
  const SpaceTable({
    super.key,
    required this.kind,
    required this.day,
    required this.rooms,
    required this.roomId,
    required this.hours,
    required this.onPress,
  });

  final SpaceKind kind;

  /// 여는 날이다.
  final SpaceDay day;
  final List<SpaceRoom> rooms;

  /// 고른 방과, 고른 칸이 시작하는 시.
  final String? roomId;
  final List<int> hours;
  final void Function(SpaceRoom room, int hour) onPress;

  @override
  State<SpaceTable> createState() => _SpaceTableState();
}

class _SpaceTableState extends State<SpaceTable> {
  final _next = GlobalKey();

  /// 이어서 누를 칸. 마지막 줄을 골랐으면 그 칸이다.
  int? get _nextHour => widget.hours.isEmpty ? null : math.min(widget.hours.last + 1, widget.day.closes! - 1);

  @override
  void didUpdateWidget(SpaceTable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.hours.isEmpty) return;
    if (widget.roomId == oldWidget.roomId && widget.hours.last == oldWidget.hours.lastOrNull) return;
    // 고르면 아래에 신청 버튼이 나온다. 이어서 누를 칸이 가리지 않게 올린다
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final cell = _next.currentContext;
      if (cell == null) return;
      Scrollable.ensureVisible(
        cell,
        duration: AppMotion.of(context, AppMotion.fast),
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final textTheme = Theme.of(context).textTheme;
    final cellHeight = scaler.scale(_cellHeight), headHeight = scaler.scale(_headHeight);
    final hours = [for (var hour = widget.day.opens!; hour < widget.day.closes!; hour++) hour];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s12,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(width: AppSpace.s20),
            ExcludeSemantics(
              child: SizedBox(
                width: scaler.scale(_timeWidth),
                child: Column(
                  spacing: AppSpace.s4,
                  children: [
                    SizedBox(height: headHeight),
                    for (final hour in hours)
                      Container(
                        height: cellHeight,
                        alignment: Alignment.centerLeft,
                        child: Text('$hour시', style: textTheme.bodyLarge?.copyWith(fontWeight: AppFont.bold)),
                      ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.only(right: AppSpace.s20),
                child: Row(
                  spacing: AppSpace.s4,
                  children: [
                    for (final room in widget.rooms)
                      SizedBox(
                        width: scaler.scale(_roomWidth),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: AppSpace.s4,
                          children: [
                            SizedBox(
                              height: headHeight,
                              child: _RoomHead(kind: widget.kind, room: room),
                            ),
                            for (final hour in hours)
                              SizedBox(
                                key: room.id == widget.roomId && hour == _nextHour ? _next : null,
                                height: cellHeight,
                                child: _Cell(
                                  label: '${spaceLabel(widget.kind, room.name)} $hour시',
                                  free: room.free.contains(hour),
                                  selected: room.id == widget.roomId && widget.hours.contains(hour),
                                  onTap: () => widget.onPress(room, hour),
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const ExcludeSemantics(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpace.s20),
            child: Wrap(
              spacing: AppSpace.s16,
              runSpacing: AppSpace.s4,
              children: [
                _Legend(free: true, label: '비어 있어요'),
                _Legend(free: false, label: '예약할 수 없어요'),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _RoomHead extends StatelessWidget {
  const _RoomHead({required this.kind, required this.room});

  final SpaceKind kind;
  final SpaceRoom room;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
        children: [
          Text(
            kind == SpaceKind.study ? spaceLabel(kind, room.name) : room.name,
            style: textTheme.bodyLarge?.copyWith(fontWeight: AppFont.bold),
          ),
          Text('${room.minPeople}~${room.maxPeople}명', style: textTheme.bodyMedium),
        ],
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({required this.label, required this.free, required this.selected, required this.onTap});

  final String label;
  final bool free;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    if (!free) {
      return Semantics(
        label: '$label, 예약할 수 없어요',
        excludeSemantics: true,
        child: const Center(child: _Dash()),
      );
    }
    final colors = context.colors;
    void press() {
      AppHaptics.select();
      onTap();
    }

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      onTap: press,
      child: Material(
        color: selected ? colors.fgBrand : colors.bgNeutralWeak,
        borderRadius: BorderRadius.circular(AppRadius.r2),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: press,
          child: selected ? const Center(child: LineIcon(_checkPath, size: 20, color: AppColors.onSolid)) : null,
        ),
      ),
    );
  }
}

class _Dash extends StatelessWidget {
  const _Dash();

  @override
  Widget build(BuildContext context) => Text('–', style: TextStyle(color: context.colors.fgSubtle));
}

class _Legend extends StatelessWidget {
  const _Legend({required this.free, required this.label});

  final bool free;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: AppSpace.s6,
    children: [
      if (free)
        Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            color: context.colors.bgNeutralWeak,
            borderRadius: BorderRadius.circular(AppRadius.r1),
          ),
        )
      else
        const _Dash(),
      MutedText(label),
    ],
  );
}
