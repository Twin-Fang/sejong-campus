import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import 'app_button.dart';

/// 되돌리기 어려운 일을 하기 전에 묻는다. [confirmLabel]을 누르면 true, "닫기"나 창 밖을 누르면 false다.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String confirmLabel,
  String? message,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) {
      final textTheme = Theme.of(context).textTheme;
      return Dialog(
        backgroundColor: context.colors.bgFloating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.r6)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(title, textAlign: TextAlign.center, style: textTheme.titleLarge),
                if (message != null) ...[
                  const SizedBox(height: 8),
                  Text(message, textAlign: TextAlign.center, style: textTheme.bodyMedium),
                ],
                const SizedBox(height: 24),
                Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: AppButton(label: '닫기', neutral: true, onPressed: () => Navigator.pop(context, false)),
                    ),
                    Expanded(
                      child: AppButton(label: confirmLabel, onPressed: () => Navigator.pop(context, true)),
                    ),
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
