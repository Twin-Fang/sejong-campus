import 'package:flutter/material.dart';

import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../domain/entities/answer_report_reason.dart';

/// 답변을 신고하는 이유를 고른다. 닫으면 null이다.
Future<AnswerReportReason?> showReportSheet(BuildContext context) {
  final textTheme = Theme.of(context).textTheme;
  return showAppBottomSheet<AnswerReportReason>(
    context,
    builder: (context) => SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Semantics(header: true, child: Text('어떤 점이 문제예요?', style: textTheme.titleLarge)),
          ),
          for (final reason in AnswerReportReason.values)
            InkWell(
              onTap: () => Navigator.of(context).pop(reason),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                child: Text(reason.label, style: textTheme.bodyLarge),
              ),
            ),
        ],
      ),
    ),
  );
}
