import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../chat_sizes.dart';

/// 읽지 않은 수를 적은 동그란 배지. [label]은 화면 낭독기가 읽는 글이다.
class UnreadBadge extends StatelessWidget {
  const UnreadBadge(this.count, {super.key, required this.label, this.size = ChatSize.badge});

  final int count;
  final String label;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    constraints: BoxConstraints(minWidth: MediaQuery.textScalerOf(context).scale(size), minHeight: size),
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4),
    decoration: ShapeDecoration(color: context.colors.fgBrand, shape: const StadiumBorder()),
    child: Text(
      count > 99 ? '99+' : '$count',
      semanticsLabel: label,
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        fontSize: ChatSize.badgeFont,
        height: size / ChatSize.badgeFont,
        color: AppColors.onSolid,
        fontWeight: AppFont.bold,
      ),
    ),
  );
}
