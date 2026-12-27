import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../chat_sizes.dart';

/// 대화 위에 뜬 카드. 고정한 공지와 새 메시지 미리 보기가 같은 모양이다.
class FloatingCard extends StatelessWidget {
  const FloatingCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Material(
    color: context.colors.bgFloating,
    elevation: 4,
    shadowColor: context.colors.shadow,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(ChatSize.cardRadius),
      side: BorderSide(color: context.colors.strokeWeak),
    ),
    child: child,
  );
}
