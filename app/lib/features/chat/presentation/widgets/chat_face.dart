import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_size.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../auth/presentation/widgets/avatar_image.dart';
import '../../domain/entities/chat.dart';

const _peoplePath =
    'M9 5a3 3 0 1 0 0 6a3 3 0 1 0 0-6M3.500 19v-1a4 4 0 0 1 4-4h3a4 4 0 0 1 4 4v1M15.500 5.300a3 3 0 0 1 0 5.400M17 14.200a4 4 0 0 1 3.500 3.800v1';

/// 방의 얼굴. 1:1은 상대의 캐릭터, 단체는 여러 사람 그림이다.
class ChatFace extends StatelessWidget {
  const ChatFace(this.room, {super.key, required this.size});

  final ChatRoom room;
  final double size;

  @override
  Widget build(BuildContext context) => room.isGroup
      ? Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: context.colors.bgNeutralWeak,
            borderRadius: BorderRadius.circular(size * AppSize.avatarRadius),
          ),
          child: const LineIcon(_peoplePath),
        )
      : AvatarImage(room.peerAvatar, size: size);
}
