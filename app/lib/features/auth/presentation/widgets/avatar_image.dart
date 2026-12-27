import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_size.dart';
import '../../domain/entities/avatar.dart';

/// 캐릭터를 둥근 사각형으로 보인다. 그림의 바탕이 흰색이라 흰 칸에 담는다.
class AvatarImage extends StatelessWidget {
  const AvatarImage(
    this.avatar, {
    super.key,
    required this.size,
    this.radius = AppSize.avatarRadius,
    this.inset = AppSize.avatarInset,
  });

  final Avatar avatar;
  final double size;

  /// 모서리와 안쪽 여백(크기에 대한 비율). 채팅은 더 둥글다.
  final double radius;
  final double inset;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * inset),
      // 테두리는 그림 위에 그려야 흰 바탕에 가리지 않는다
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * radius),
        border: Border.all(color: context.colors.strokeWeak),
      ),
      decoration: BoxDecoration(color: AppColors.onSolid, borderRadius: BorderRadius.circular(size * radius)),
      child: Image.asset(avatar.asset, excludeFromSemantics: true),
    );
  }
}
