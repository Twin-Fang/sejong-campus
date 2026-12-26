import 'package:flutter/material.dart';

import '../../../../core/theme/app_space.dart';
import '../../../market/presentation/widgets/form_fields.dart';
import '../../../notice/presentation/notice_labels.dart';

/// 끝나는 때를 고르는 방법. 시각은 모두 서울 시각이다.
enum EndChoice {
  halfHour('30분 뒤'),
  hour('1시간 뒤'),
  twoHours('2시간 뒤'),
  threeHours('3시간 뒤'),
  tonight('오늘 밤까지'),
  pick('직접 고르기'),
  none('정하지 않기');

  const EndChoice(this.label);

  final String label;

  /// 정하지 않았거나 아직 고르지 않았으면 null이다.
  DateTime? endFrom(DateTime now, DateTime? picked) => switch (this) {
    halfHour => now.add(const Duration(minutes: 30)),
    hour => now.add(const Duration(hours: 1)),
    twoHours => now.add(const Duration(hours: 2)),
    threeHours => now.add(const Duration(hours: 3)),
    tonight => DateTime(now.year, now.month, now.day, 23, 59),
    pick => picked == null ? null : seoulTime(picked),
    none => null,
  };
}

class EndField extends StatelessWidget {
  const EndField({
    super.key,
    required this.options,
    required this.choice,
    required this.picked,
    required this.onChoose,
    required this.onPick,
  });

  final List<EndChoice> options;
  final EndChoice? choice;
  final DateTime? picked;
  final ValueChanged<EndChoice> onChoose;
  final ValueChanged<DateTime> onPick;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(AppSpace.s20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s20,
      children: [
        ChipField(
          label: '끝나는 때',
          options: [for (final option in options) (option, option.label)],
          selected: choice,
          onSelect: onChoose,
        ),
        if (choice == EndChoice.pick) WhenField(label: '날짜와 시각', at: picked, onChanged: onPick),
      ],
    ),
  );
}
