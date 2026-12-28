import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../auth/domain/entities/avatar.dart';
import '../../../auth/presentation/widgets/avatar_image.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../feed/presentation/feed_labels.dart' show personPath;
import '../../domain/entities/chat.dart';
import '../chat_sizes.dart';

const _peoplePath =
    'M9 5a3 3 0 1 0 0 6a3 3 0 1 0 0-6M3.5 19v-1a4 4 0 0 1 4-4h3a4 4 0 0 1 4 4v1M15.5 5.3a3 3 0 0 1 0 5.4M17 14.2a4 4 0 0 1 3.5 3.8v1';

/// 방의 얼굴. 1:1은 상대의 캐릭터, 단체는 다른 사람 두 명의 캐릭터다. 나만 있으면 여러 사람 그림이다.
class ChatFace extends StatelessWidget {
  const ChatFace(this.room, {super.key, required this.size});

  final ChatRoom room;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (room.peer case final peer?) return SenderFace(name: peer, avatar: room.peerAvatar, size: size);
    return switch (room.avatars) {
      [final first, final second, ...] => SizedBox.square(
        dimension: size,
        child: Stack(
          children: [
            ChatPortrait(first, size: size * 2 / 3),
            Positioned(right: 0, bottom: 0, child: ChatPortrait(second, size: size * 2 / 3)),
          ],
        ),
      ),
      [final only] => ChatPortrait(only, size: size),
      _ => _IconFace(_peoplePath, size: size),
    };
  }
}

/// 말한 사람의 캐릭터. 익명은 캐릭터가 없어 사람 그림이다.
class SenderFace extends StatelessWidget {
  const SenderFace({super.key, required this.name, required this.avatar, required this.size});

  final String name;
  final ProfileFace avatar;
  final double size;

  @override
  Widget build(BuildContext context) =>
      isAnonymous(name) ? _IconFace(personPath, size: size) : ChatPortrait(avatar, size: size);
}

/// 채팅에서 쓰는 캐릭터. 다른 화면보다 둥글다.
class ChatPortrait extends StatelessWidget {
  const ChatPortrait(this.avatar, {super.key, required this.size});

  final ProfileFace avatar;
  final double size;

  @override
  Widget build(BuildContext context) =>
      AvatarImage(avatar, size: size, radius: ChatSize.faceRadius, inset: ChatSize.faceInset);
}

class _IconFace extends StatelessWidget {
  const _IconFace(this.path, {required this.size});

  final String path;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: context.colors.bgNeutralWeak,
      borderRadius: BorderRadius.circular(size * ChatSize.faceRadius),
    ),
    child: LineIcon(path, size: size / 2),
  );
}
