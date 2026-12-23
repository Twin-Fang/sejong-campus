import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';

/// 아래에서 올라오는 판에서 하나를 고른다. 그냥 닫으면 null이다.
Future<T?> showOptionSheet<T>(
  BuildContext context, {
  required String title,
  required List<(T, String)> options,
  String? message,
}) => showAppBottomSheet<T>(
  context,
  builder: (context) {
    final textTheme = Theme.of(context).textTheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: AppSpace.s8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpace.s4,
              children: [
                Text(keepWords(title), style: textTheme.titleLarge),
                if (message != null) Text(keepWords(message), style: textTheme.bodyMedium),
              ],
            ),
          ),
          for (final (value, label) in options)
            InkWell(
              onTap: () => Navigator.pop(context, value),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s16),
                child: Text(label, style: textTheme.bodyLarge),
              ),
            ),
        ],
      ),
    );
  },
);
