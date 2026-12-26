import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../gather_labels.dart';

/// 두 명부터 정원까지 한 사람 몫. [now]는 강조할 인원이다.
class FareShares extends StatelessWidget {
  const FareShares({super.key, required this.fare, required this.capacity, this.now});

  final int fare;
  final int capacity;
  final int? now;

  @override
  Widget build(BuildContext context) {
    // 큰 글자에서는 금액이 끊기지 않게 위아래로 놓는다
    final isLarge = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final cells = [for (var people = 2; people <= capacity; people++) _cell(context, people, isLarge)];
    return isLarge
        ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: AppSpace.s8, children: cells)
        : IntrinsicHeight(
            child: Row(
              children: [
                for (final (index, cell) in cells.indexed) ...[
                  if (index > 0) const VerticalDivider(width: AppSpace.s24),
                  Expanded(child: cell),
                ],
              ],
            ),
          );
  }

  Widget _cell(BuildContext context, int people, bool isLarge) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final isNow = people == now;
    final texts = [
      Text(
        '$people명이 타면',
        style: textTheme.bodyMedium?.copyWith(
          color: isNow ? colors.fgNeutral : null,
          fontWeight: isNow ? AppFont.bold : null,
        ),
      ),
      Text(
        wonText(shareOf(fare, people)),
        style: textTheme.titleLarge?.copyWith(color: isNow ? colors.fgBrand : colors.fgMuted),
      ),
    ];
    return MergeSemantics(
      child: isLarge
          ? Wrap(alignment: WrapAlignment.spaceBetween, spacing: AppSpace.s8, children: texts)
          : Column(crossAxisAlignment: CrossAxisAlignment.start, children: texts),
    );
  }
}

class FareNote extends StatelessWidget {
  const FareNote({super.key});

  @override
  Widget build(BuildContext context) =>
      Text(keepWords('실제 요금은 달라질 수 있어요. 앱에서 돈을 주고받지 않아요.'), style: Theme.of(context).textTheme.bodyMedium);
}
