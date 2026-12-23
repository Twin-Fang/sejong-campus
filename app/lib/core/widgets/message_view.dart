import 'package:flutter/material.dart';

import '../keep_words.dart';
import '../theme/app_space.dart';
import '../theme/app_colors.dart';
import 'app_button.dart';

/// 보여 줄 내용이 없거나 불러오지 못했을 때의 안내. 행동 버튼은 화면 아래에 둔다.
class MessageView extends StatelessWidget {
  const MessageView({super.key, required this.message, this.actionLabel, this.onAction});

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final label = actionLabel;
    return Padding(
      padding: const EdgeInsets.all(AppSpace.s20),
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: Text(
                keepWords(message),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: context.colors.fgMuted),
              ),
            ),
          ),
          if (label != null) AppButton(label: label, onPressed: onAction),
        ],
      ),
    );
  }
}
