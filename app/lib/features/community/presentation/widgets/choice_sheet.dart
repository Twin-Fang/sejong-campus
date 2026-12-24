import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/line_icon.dart';

const _checkPath = 'M5 12.5l4.5 4.5L19 7.5';

typedef Choice<T> = ({T value, String label, String? detail});

/// 하나를 고르는 창. 고른 값을 돌려주고, 닫으면 null이다. [leading]은 고르는 것 위에 놓는 스위치 같은 줄이다.
Future<T?> showChoiceSheet<T>(
  BuildContext context, {
  required String title,
  required List<Choice<T>> choices,
  String? message,
  T? selected,
  Widget? leading,
}) {
  return showAppBottomSheet<T>(
    context,
    builder: (context) {
      final colors = context.colors;
      final textTheme = Theme.of(context).textTheme;
      return Padding(
        padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 큰 글자에서는 고를 것이 화면보다 길어진다
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(keepWords(title), style: textTheme.titleLarge?.copyWith(fontSize: AppFont.s21)),
                    ),
                    if (message != null) ...[
                      const SizedBox(height: AppSpace.s6),
                      Text(keepWords(message), style: textTheme.bodyMedium?.copyWith(fontSize: AppFont.s16)),
                    ],
                    const SizedBox(height: AppSpace.s8),
                    if (leading != null) ...[leading, const Divider()],
                    for (final choice in choices) ...[
                      Semantics(
                        button: true,
                        selected: selected == null ? null : choice.value == selected,
                        child: InkWell(
                          onTap: () {
                            AppHaptics.select();
                            Navigator.pop(context, choice.value);
                          },
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 56),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: AppSpace.s6),
                              child: Row(
                                spacing: AppSpace.s12,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(choice.label, style: textTheme.bodyLarge),
                                        if (choice.detail case final detail?)
                                          Text(detail, style: textTheme.bodyMedium?.copyWith(color: colors.fgSubtle)),
                                      ],
                                    ),
                                  ),
                                  if (selected != null && choice.value == selected)
                                    LineIcon(_checkPath, color: colors.fgBrand),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      const Divider(),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpace.s16),
            AppButton(label: '닫기', neutral: true, onPressed: () => Navigator.pop(context)),
          ],
        ),
      );
    },
  );
}
