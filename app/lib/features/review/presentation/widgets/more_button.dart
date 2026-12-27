import 'package:flutter/material.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/notice_toast.dart';
import 'review_style.dart';

/// 목록 끝에서 폭을 채우는 "더 보기". 실패하면 알리기만 한다.
class MoreButton extends StatelessWidget {
  const MoreButton({super.key, required this.label, required this.onMore});

  final String label;
  final Future<void> Function() onMore;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(reviewInset, AppSpace.s20, reviewInset, 0),
    child: FilledButton(
      onPressed: () async {
        try {
          await onMore();
        } catch (error) {
          if (context.mounted) showErrorNotice(context, errorMessageOf(error));
        }
      },
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(44),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        backgroundColor: context.colors.bgNeutralWeak,
        foregroundColor: context.colors.fgMuted,
        textStyle: reviewText(context, size: AppFont.s13, line: 18, bold: true),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.r2)),
      ),
      child: Text(label),
    ),
  );
}
