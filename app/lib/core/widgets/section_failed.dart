import 'package:flutter/material.dart';

import '../keep_words.dart';
import '../theme/app_colors.dart';
import 'app_button.dart';

/// 화면의 한 구역만 불러오지 못했을 때의 안내. 화면 전체면 MessageView.error를 쓴다.
class SectionFailed extends StatelessWidget {
  const SectionFailed(this.message, {super.key, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(keepWords(message), style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: context.colors.fgMuted)),
      AppLinkButton(label: '다시 시도하기', onPressed: onRetry),
    ],
  );
}
