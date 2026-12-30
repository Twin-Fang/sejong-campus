import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_size.dart';
import '../../domain/entities/avatar.dart';
import 'profile_photo.dart';

/// 프로필 사진이나 캐릭터를 둥근 사각형으로 보인다. 캐릭터는 그림의 바탕이 흰색이라 흰 칸에 담는다.
class AvatarImage extends StatelessWidget {
  const AvatarImage(
    this.face, {
    super.key,
    required this.size,
    this.radius = AppSize.avatarRadius,
    this.inset = AppSize.avatarInset,
    this.hasBorder = true,
  });

  final ProfileFace face;
  final double size;

  /// 모서리와 안쪽 여백(크기에 대한 비율). 채팅은 더 둥글다. 사진은 여백 없이 채운다.
  final double radius;
  final double inset;

  /// 끄면 테두리 없이 캐릭터만 보인다.
  final bool hasBorder;

  @override
  Widget build(BuildContext context) {
    final character = Padding(
      padding: EdgeInsets.all(size * inset),
      child: Image.asset(face.character.asset, excludeFromSemantics: true),
    );
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      // 테두리는 그림 위에 그려야 흰 바탕에 가리지 않는다
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * radius),
        border: hasBorder ? Border.all(color: context.colors.strokeWeak) : null,
      ),
      decoration: BoxDecoration(color: AppColors.onSolid, borderRadius: BorderRadius.circular(size * radius)),
      child: switch (face.photo) {
        final path? => ProfilePhoto(path, size: size, character: character),
        null => character,
      },
    );
  }
}
