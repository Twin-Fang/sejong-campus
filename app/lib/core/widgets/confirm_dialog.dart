import 'package:flutter/material.dart';

import '../keep_words.dart';
import '../theme/app_space.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import 'app_button.dart';

/// 되돌리기 어려운 일을 하기 전에 묻는다. [confirmLabel]을 누르면 true, [closeLabel]이나 창 밖을 누르면 false다.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String confirmLabel,
  String? message,
  String closeLabel = '닫기',
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) {
      final textTheme = Theme.of(context).textTheme;
      // 큰 글자에서는 버튼 이름이 끊기지 않게 위아래로 놓는다
      final large = MediaQuery.textScalerOf(context).scale(1) > 1.3;
      return Dialog(
        backgroundColor: context.colors.bgFloating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.r6)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          // 글자가 크면 글과 버튼이 화면보다 길어진다
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(AppSpace.s24, AppSpace.s28, AppSpace.s24, AppSpace.s24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(keepWords(title), textAlign: TextAlign.center, style: textTheme.titleLarge),
                if (message != null) ...[
                  const SizedBox(height: AppSpace.s8),
                  Text(keepWords(message), textAlign: TextAlign.center, style: textTheme.bodyMedium),
                ],
                const SizedBox(height: AppSpace.s24),
                Flex(
                  direction: large ? Axis.vertical : Axis.horizontal,
                  mainAxisSize: large ? MainAxisSize.min : MainAxisSize.max,
                  crossAxisAlignment: large ? CrossAxisAlignment.stretch : CrossAxisAlignment.center,
                  spacing: AppSpace.s8,
                  children: [
                    for (final button in [
                      AppButton(label: closeLabel, neutral: true, onPressed: () => Navigator.pop(context, false)),
                      AppButton(label: confirmLabel, onPressed: () => Navigator.pop(context, true)),
                    ])
                      large ? button : Expanded(child: button),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
  return confirmed ?? false;
}
