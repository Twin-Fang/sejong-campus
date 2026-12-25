import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../notice/presentation/notice_labels.dart';

const _downPath = 'm6 9 6 6 6-6';
const _minusPath = 'M6 12h12';
const _plusPath = 'M12 6v12M6 12h12';
const _minHeight = 52.0;

// 서버가 받는 인원과 같다. 글쓴이도 센다
const _minPeople = 2;
const _maxPeople = 100;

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

/// 금액 칸과 다른 칸을 나란히 둔다. 1억 원까지 잘리지 않을 폭이 모자라거나 글자를 크게 쓰면 위아래로 놓는다.
class FieldPair extends StatelessWidget {
  const FieldPair({super.key, required this.money, required this.other});

  static const _moneyWidth = 190.0;
  static const _otherWidth = 148.0;

  final Widget money;
  final Widget other;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1);
    return LayoutBuilder(
      builder: (_, constraints) {
        final room = constraints.maxWidth - AppSpace.s12;
        final moneyWidth = max(_moneyWidth * scale, room / 2);
        return scale > 1.3 || room - moneyWidth < _otherWidth
            ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: AppSpace.s20, children: [money, other])
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpace.s12,
                children: [
                  SizedBox(width: moneyWidth, child: money),
                  Expanded(child: other),
                ],
              );
      },
    );
  }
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

/// 나를 포함한 인원을 하나씩 늘리고 줄인다. [least]보다 줄일 수 없다.
class PeopleField extends StatelessWidget {
  const PeopleField({super.key, required this.label, required this.count, required this.onChanged, this.least = 0});

  final String label;
  final int count;

  /// 이미 모인 인원.
  final int least;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final low = least > _minPeople ? least : _minPeople;
    Widget step(String tooltip, String path, int next) {
      final enabled = next >= low && next <= _maxPeople;
      return IconButton(
        tooltip: tooltip,
        onPressed: enabled
            ? () {
                AppHaptics.select();
                onChanged(next);
              }
            : null,
        icon: LineIcon(path, size: 20, color: enabled ? colors.fgMuted : colors.fgPlaceholder),
      );
    }

    return LabeledField(
      label: label,
      child: Container(
        constraints: const BoxConstraints(minHeight: _minHeight),
        decoration: BoxDecoration(color: colors.bgNeutralWeak, borderRadius: BorderRadius.circular(AppRadius.r3)),
        child: Row(
          children: [
            step('한 명 줄이기', _minusPath, count - 1),
            Expanded(
              child: Semantics(
                liveRegion: true,
                child: Text('$count명', textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
              ),
            ),
            step('한 명 늘리기', _plusPath, count + 1),
          ],
        ),
      ),
    );
  }
}
