import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_space.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/skeleton.dart';

/// 값이 아직 없는 화면: 받는 중이면 뼈대, 실패했으면 까닭과 "다시 시도하기".
class PendingView extends StatelessWidget {
  const PendingView({super.key, required this.async, required this.failed, required this.onRetry});

  final AsyncValue<Object?> async;

  /// 실패했을 때의 제목("글을 불러오지 못했어요").
  final String failed;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (async.hasError && !async.isLoading) {
      // 하단 메뉴가 떠 있는 탭에서는 버튼을 메뉴 위에 둔다
      return Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
        child: MessageView(
          message: '$failed\n${errorMessageOf(async.error!)}',
          actionLabel: '다시 시도하기',
          onAction: onRetry,
        ),
      );
    }
    return const Padding(
      padding: EdgeInsets.all(AppSpace.s20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpace.s16,
        children: [Skeleton(width: 64), Skeleton(height: 28), Skeleton(width: 180), Skeleton(height: 96)],
      ),
    );
  }
}
