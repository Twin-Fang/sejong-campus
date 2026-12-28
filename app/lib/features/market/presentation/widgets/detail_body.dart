import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';

/// 이름과 값이 있는 줄들. 위아래와 사이에 얇은 선이 있다.
class DetailFacts extends StatelessWidget {
  const DetailFacts(
    this.facts, {
    super.key,
    this.padding = const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s16, AppSpace.s20, 0),
  });

  final List<(String, Widget)> facts;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Padding(
    padding: padding,
    child: Column(
      children: [
        for (final (name, value) in facts) ...[
          const Divider(),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpace.s12,
              children: [
                SizedBox(
                  width: MediaQuery.textScalerOf(context).scale(72),
                  child: Text(name, style: Theme.of(context).textTheme.bodyMedium),
                ),
                Expanded(child: value),
              ],
            ),
          ),
        ],
        const Divider(),
      ],
    ),
  );
}

/// 옅은 바탕에 적는 안내.
class DetailTip extends StatelessWidget {
  const DetailTip(
    this.text, {
    super.key,
    this.padding = const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s16, AppSpace.s20, 0),
  });

  final String text;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Padding(
    padding: padding,
    child: DecoratedBox(
      decoration: BoxDecoration(color: context.colors.bgNeutralWeak, borderRadius: BorderRadius.circular(AppRadius.r3)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s14),
        child: Text(keepWords(text), style: Theme.of(context).textTheme.bodyMedium),
      ),
    ),
  );
}
