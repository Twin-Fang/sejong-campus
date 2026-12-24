import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_space.dart';

/// 화면 아래에 붙은 주 버튼 자리. 위에 얇은 선이 있고 [note]는 버튼 위에 적는다.
class BottomDock extends StatelessWidget {
  const BottomDock({super.key, required this.child, this.note});

  final Widget child;
  final String? note;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      border: Border(top: BorderSide(color: context.colors.strokeWeak)),
    ),
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s10,
      children: [
        if (note case final note?)
          Text(keepWords(note), textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium),
        child,
      ],
    ),
  );
}
