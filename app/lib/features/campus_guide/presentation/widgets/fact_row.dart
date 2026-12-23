import 'package:flutter/material.dart';

import '../../../../core/theme/app_space.dart';

const _labelWidth = 88.0;

/// 이름표와 값이 나란한 한 줄.
class FactRow extends StatelessWidget {
  const FactRow(this.label, this.child, {super.key});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpace.s2),
    child: MergeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        spacing: AppSpace.s8,
        children: [
          SizedBox(
            width: MediaQuery.textScalerOf(context).scale(_labelWidth),
            child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
          ),
          Expanded(child: child),
        ],
      ),
    ),
  );
}
