import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../providers/community_data_providers.dart';

/// 네모난 작은 사진. 받는 동안이나 받지 못했을 때는 빈 칸이다.
class AttachmentThumb extends ConsumerWidget {
  const AttachmentThumb({super.key, required this.postId, required this.id, required this.size});

  final String? postId;
  final String id;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bytes = ref.watch(attachmentImageProvider((postId: postId, id: id))).value;
    return ClipRRect(
      borderRadius: BorderRadius.circular(size / 8),
      child: Container(
        width: size,
        height: size,
        color: context.colors.bgNeutralWeak,
        child: bytes == null
            ? null
            : Image.memory(
                bytes,
                fit: BoxFit.cover,
                // 원본 크기로 풀면 목록에서 메모리를 많이 쓴다
                cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round(),
                gaplessPlayback: true,
                excludeFromSemantics: true,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
      ),
    );
  }
}
