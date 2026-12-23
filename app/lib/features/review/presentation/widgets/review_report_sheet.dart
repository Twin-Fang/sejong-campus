import 'package:flutter/material.dart';

import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';

// 웹(ReviewItem.tsx)과 같은 글을 그대로 서버에 보낸다
const _reasons = ['욕설이나 비하가 있어요', '수업과 상관없는 내용이에요', '광고예요', '개인정보가 있어요'];

/// 신고하는 이유를 고른다. 닫으면 null이다.
Future<String?> showReviewReportSheet(BuildContext context) {
  final textTheme = Theme.of(context).textTheme;
  return showAppBottomSheet<String>(
    context,
    builder: (context) => SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: AppSpace.s12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s8),
            child: Semantics(header: true, child: Text('왜 신고해요?', style: textTheme.titleLarge)),
          ),
          for (final reason in _reasons)
            InkWell(
              onTap: () => Navigator.of(context).pop(reason),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s14),
                child: Text(reason, style: textTheme.bodyLarge),
              ),
            ),
        ],
      ),
    ),
  );
}
