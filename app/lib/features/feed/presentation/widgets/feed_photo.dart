import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../feed_labels.dart';
import '../providers/feed_data_providers.dart';

/// 로그인해야 받는 사진 한 장. 자리는 부모가 정한다. 볼 수 없게 됐으면 조용한 그림을, 받지 못했으면 다시 받기를 둔다.
class FeedPhoto extends ConsumerWidget {
  const FeedPhoto(this.path, {super.key, required this.label, this.small = false});

  final String path;

  /// 화면 낭독기가 읽는 이름. 비었으면 읽지 않는다.
  final String label;

  /// 모아 보는 작은 칸이면 글 없이 그림만 둔다.
  final bool small;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(feedPhotoProvider(path));
    final bytes = async.isReloading ? null : async.value;
    if (bytes != null) {
      return LayoutBuilder(
        builder: (context, box) => Image.memory(
          bytes,
          width: box.maxWidth,
          height: box.maxHeight,
          fit: BoxFit.cover,
          // 원본 크기로 풀면 목록에서 메모리를 많이 쓴다. 작은 칸은 폭보다 긴 쪽이 커서 두 배로 푼다
          cacheWidth: (box.maxWidth * MediaQuery.devicePixelRatioOf(context) * (small ? 1.5 : 1)).round(),
          gaplessPlayback: true,
          semanticLabel: label.isEmpty ? null : label,
          excludeFromSemantics: label.isEmpty,
          errorBuilder: (_, _, _) => _Missing(small: small),
        ),
      );
    }
    if (!async.hasError || async.isLoading) return ColoredBox(color: context.colors.bgNeutralWeak);
    final gone = switch (async.error) {
      AppException(statusCode: 404) => true,
      _ => false,
    };
    return _Missing(small: small, onRetry: gone ? null : () => ref.invalidate(feedPhotoProvider(path)));
  }
}

class _Missing extends StatelessWidget {
  const _Missing({required this.small, this.onRetry});

  final bool small;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final color = context.colors.fgSubtle;
    return ColoredBox(
      color: context.colors.bgNeutralWeak,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpace.s8,
          children: [
            LineIcon(photoPath, size: small ? 24 : 40, color: color),
            if (!small)
              Text(
                onRetry == null ? '지금은 볼 수 없는 사진이에요' : '사진을 불러오지 못했어요',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            if (!small && onRetry != null) TextButton(onPressed: onRetry, child: const Text('다시 시도하기')),
          ],
        ),
      ),
    );
  }
}
