import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../notice/presentation/notice_labels.dart';

const _downPath = 'm6 9 6 6 6-6';
const _minHeight = 52.0;

/// 입력 칸과 같은 모양의 이름표가 위에 붙은 자리.
class LabeledField extends StatelessWidget {
  const LabeledField({super.key, required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpace.s8,
    children: [
      Text(label, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: AppFont.semibold)),
      child,
    ],
  );
}

/// 여럿 가운데 하나를 고르는 칩들.
class ChipField<T> extends StatelessWidget {
  const ChipField({
    super.key,
    required this.label,
    required this.options,
    required this.selected,
    required this.onSelect,
  });

  final String label;
  final List<(T, String)> options;
  final T? selected;
  final ValueChanged<T> onSelect;

  @override
  Widget build(BuildContext context) => LabeledField(
    label: label,
    child: Wrap(
      spacing: AppSpace.s8,
      runSpacing: AppSpace.s8,
      children: [
        for (final (value, text) in options)
          AppChip(label: text, selected: value == selected, onTap: () => onSelect(value)),
      ],
    ),
  );
}

/// 누르면 달력과 시계가 차례로 뜨는 칸.
class WhenField extends StatelessWidget {
  const WhenField({super.key, required this.label, required this.at, required this.onChanged});

  final String label;
  final DateTime? at;
  final ValueChanged<DateTime> onChanged;

  Future<void> _pick(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final now = seoulNow(), today = DateTime(now.year, now.month, now.day);
    final current = at == null ? null : seoulTime(at!);
    final day = await showDatePicker(
      context: context,
      initialDate: current == null || current.isBefore(today) ? today : current,
      firstDate: today,
      lastDate: DateTime(now.year + 1, now.month, now.day - 1),
      cancelText: '닫기',
      confirmText: '고르기',
    );
    if (day == null || !context.mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current ?? DateTime(now.year, now.month, now.day, now.hour + 1)),
      cancelText: '닫기',
      confirmText: '고르기',
    );
    if (time == null || !context.mounted) return;
    // 고른 것은 서울 시각이다
    onChanged(DateTime.utc(day.year, day.month, day.day, time.hour, time.minute).subtract(const Duration(hours: 9)));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final at = this.at;
    return MergeSemantics(
      child: LabeledField(
        label: label,
        child: Material(
          color: colors.bgNeutralWeak,
          borderRadius: BorderRadius.circular(AppRadius.r3),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => _pick(context),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: _minHeight),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s12),
                child: Row(
                  children: [
                    Expanded(
                      child: at == null
                          ? Text(
                              '골라 주세요',
                              style: textTheme.bodyLarge?.copyWith(color: colors.fgSubtle, fontWeight: AppFont.regular),
                            )
                          : Text(whenText(at), style: textTheme.titleLarge),
                    ),
                    LineIcon(_downPath, size: 20, color: colors.fgSubtle),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
