import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/line_icon.dart';

/// 보여 줄 글이 없을 때. 버튼은 글 바로 아래에 둔다.
class MarketEmpty extends StatelessWidget {
  const MarketEmpty({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final String icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      // 떠 있는 하단 메뉴를 뺀 자리의 가운데에 둔다
      padding: const EdgeInsets.all(AppSpace.s32).add(EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom)),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: AppSpace.s8,
        children: [
          LineIcon(icon, size: 40),
          Text(keepWords(title), textAlign: TextAlign.center, style: textTheme.titleLarge),
          Text(keepWords(message), textAlign: TextAlign.center, style: textTheme.bodyMedium),
          if (actionLabel case final label?)
            Padding(
              padding: const EdgeInsets.only(top: AppSpace.s12),
              child: AppButton(label: label, neutral: true, compact: true, onPressed: onAction),
            ),
        ],
      ),
    );
  }
}
