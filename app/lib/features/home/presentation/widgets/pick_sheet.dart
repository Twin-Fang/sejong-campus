import 'package:flutter/material.dart';

import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_chip.dart';

/// 묶음에서 여럿을 고르는 판. 1개부터 [max]개까지 고른 차례대로 돌려주고, 그냥 닫으면 null이다.
class PickSheet<T> extends StatefulWidget {
  const PickSheet({
    super.key,
    required this.title,
    required this.groups,
    required this.labelOf,
    required this.selected,
    required this.max,
  });

  final String title;
  final Map<String, List<T>> groups;
  final String Function(T value) labelOf;
  final List<T> selected;
  final int max;

  @override
  State<PickSheet<T>> createState() => _PickSheetState<T>();
}

class _PickSheetState<T> extends State<PickSheet<T>> {
  late List<T> _picked = widget.selected;

  void _toggle(T value) => setState(() {
    _picked = _picked.contains(value)
        ? [
            for (final picked in _picked)
              if (picked != value) picked,
          ]
        : [..._picked, value];
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final max = widget.max;
    final count = _picked.length;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.s8,
              children: [
                Semantics(header: true, child: Text(widget.title, style: textTheme.titleLarge)),
                Text('고른 순서대로 보여요. $max개까지 고를 수 있어요.', style: textTheme.bodyMedium),
                for (final MapEntry(key: name, value: values) in widget.groups.entries) ...[
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpace.s12),
                    child: Text(name, style: textTheme.bodyMedium),
                  ),
                  Wrap(
                    spacing: AppSpace.s8,
                    runSpacing: AppSpace.s8,
                    children: [
                      for (final value in values)
                        AppChip(
                          label: widget.labelOf(value),
                          selected: _picked.contains(value),
                          onTap: () => _toggle(value),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(AppSpace.s20),
          child: AppButton(
            label: count == 0
                ? '1개부터 고를 수 있어요'
                : count > max
                ? '${count - max}개를 빼면 넣을 수 있어요'
                : '$count개 골랐어요 · 홈에 넣기',
            onPressed: count == 0 || count > max ? null : () => Navigator.pop(context, _picked),
          ),
        ),
      ],
    );
  }
}
