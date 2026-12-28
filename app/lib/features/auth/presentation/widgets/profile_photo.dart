import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../auth_providers.dart';

/// 올린 프로필 사진. [size]의 칸을 채운다. 받지 못하면 [character]를 보인다.
class ProfilePhoto extends ConsumerWidget {
  const ProfilePhoto(this.path, {super.key, required this.size, required this.character});

  final String path;
  final double size;
  final Widget character;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final photo = ref.watch(profilePhotoProvider(path));
    if (photo.value case final bytes?) {
      return Image.memory(
        bytes,
        width: size,
        height: size,
        fit: BoxFit.cover,
        cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round(),
        gaplessPlayback: true,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => character,
      );
    }
    return photo.hasError
        ? character
        : ColoredBox(
            color: context.colors.bgNeutralWeak,
            child: SizedBox.square(dimension: size),
          );
  }
}
