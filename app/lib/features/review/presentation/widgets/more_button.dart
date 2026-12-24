import 'package:flutter/material.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/notice_toast.dart';

/// 목록 끝의 "더 보기". 실패하면 알리기만 한다.
class MoreButton extends StatelessWidget {
  const MoreButton({super.key, required this.onMore});

  final Future<void> Function() onMore;

  @override
  Widget build(BuildContext context) => Center(
    child: AppLinkButton(
      label: '더 보기',
      onPressed: () async {
        try {
          await onMore();
        } catch (error) {
          if (context.mounted) showErrorNotice(context, errorMessageOf(error));
        }
      },
    ),
  );
}
