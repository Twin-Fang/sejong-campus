import 'package:flutter/material.dart';

import '../../../notice/presentation/notice_labels.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';

/// 누르면 달력이 뜨는 날짜 칸.
class DayField extends StatelessWidget {
  const DayField({
    super.key,
    required this.label,
    required this.day,
    required this.onChanged,
    required this.clearable,
    this.firstDay,
  });

  final String label;
  final DateTime? day;
  final DateTime? firstDay;
  final ValueChanged<DateTime?> onChanged;

  /// 고른 날을 다시 비울 수 있는지.
  final bool clearable;

  Future<void> _pick(BuildContext context) async {
    final today = seoulNow(), first = firstDay ?? DateTime(today.year - 1), day = this.day ?? today;
    final picked = await showDatePicker(
      context: context,
      initialDate: day.isBefore(first) ? first : day,
      firstDate: first,
      lastDate: DateTime(today.year + 2, 12, 31),
      cancelText: '닫기',
      confirmText: '고르기',
    );
    if (picked != null && context.mounted) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final day = this.day;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s8,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: AppFont.semibold)),
        AppButton(label: day == null ? '날짜 고르기' : pastDateLabel(day), neutral: true, onPressed: () => _pick(context)),
        if (clearable && day != null)
          Align(
            alignment: Alignment.centerLeft,
            child: AppLinkButton(label: '날짜 빼기', onPressed: () => onChanged(null)),
          ),
      ],
    );
  }
}

/// 누르면 시계가 뜨는 시각 칸. [time]은 "18:30" 꼴이다.
class ClockField extends StatelessWidget {
  const ClockField({super.key, required this.label, required this.time, required this.onChanged});

  final String label;
  final String time;
  final ValueChanged<String> onChanged;

  Future<void> _pick(BuildContext context) async {
    final [hour, minute] = time.split(':').map(int.parse).toList();
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: hour, minute: minute),
      cancelText: '닫기',
      confirmText: '고르기',
    );
    if (picked == null || !context.mounted) return;
    String two(int value) => '$value'.padLeft(2, '0');
    onChanged('${two(picked.hour)}:${two(picked.minute)}');
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpace.s8,
    children: [
      Text(label, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: AppFont.semibold)),
      AppButton(label: time, neutral: true, onPressed: () => _pick(context)),
    ],
  );
}
