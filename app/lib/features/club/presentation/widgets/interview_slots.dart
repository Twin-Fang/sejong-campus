import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../interview_labels.dart';

const _columns = 3;

/// 날마다 나눈 면접 시간. [noteOf]는 시간 아래의 작은 글이고, [onPick]이 없으면 보기만 한다.
class InterviewSlots extends StatelessWidget {
  const InterviewSlots({super.key, required this.slots, this.noteOf, this.isPicked, this.isOff, this.onPick});

  final List<DateTime> slots;
  final String Function(DateTime slot)? noteOf;
  final bool Function(DateTime slot)? isPicked;

  /// 흐리게 보이고 고를 수 없는 시간.
  final bool Function(DateTime slot)? isOff;
  final ValueChanged<DateTime>? onPick;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final MapEntry(key: day, value: times) in byDay(slots).entries) ...[
          Padding(
            padding: const EdgeInsets.only(top: AppSpace.s16, bottom: AppSpace.s8),
            child: Text(day, style: textTheme.bodyLarge?.copyWith(fontWeight: AppFont.bold)),
          ),
          for (var start = 0; start < times.length; start += _columns)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.s8),
              child: Row(
                spacing: AppSpace.s8,
                children: [
                  for (var index = start; index < start + _columns; index++)
                    Expanded(child: index < times.length ? _slot(context, times[index]) : const SizedBox.shrink()),
                ],
              ),
            ),
        ],
      ],
    );
  }

  Widget _slot(BuildContext context, DateTime slot) {
    final colors = context.colors, textTheme = Theme.of(context).textTheme;
    final picked = isPicked?.call(slot) ?? false, off = isOff?.call(slot) ?? false, onPick = this.onPick;
    final color = picked ? AppColors.onSolid : (off ? colors.fgSubtle : colors.fgNeutral);
    return Semantics(
      button: onPick != null,
      selected: picked,
      enabled: !off,
      child: Material(
        color: picked ? colors.fgBrand : colors.bgNeutralWeak,
        borderRadius: BorderRadius.circular(AppRadius.r3),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPick == null || off
              ? null
              : () {
                  AppHaptics.select();
                  onPick(slot);
                },
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 54),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  clockText(slot),
                  style: textTheme.bodyLarge?.copyWith(fontWeight: AppFont.bold, color: color),
                ),
                if (noteOf case final noteOf?)
                  Text(noteOf(slot), style: textTheme.bodySmall?.copyWith(color: picked ? color : colors.fgMuted)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
