import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';

/// 고른 것과 다음으로 가는 버튼. 목록을 어디까지 내려도 화면 아래에 남는다.
class PickedBar extends StatelessWidget {
  const PickedBar({super.key, required this.title, required this.detail, required this.action, required this.onNext});

  final String title;
  final String detail;
  final String action;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: context.colors.strokeWeak)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s12, AppSpace.s20, AppSpace.s12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              liveRegion: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(keepWords(title), style: textTheme.bodyLarge),
                  Text(keepWords(detail), style: textTheme.bodyMedium),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.s10),
            AppButton(label: action, onPressed: onNext),
          ],
        ),
      ),
    );
  }
}
