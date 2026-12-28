import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../community/presentation/community_labels.dart';
import '../../domain/entities/market_item.dart';
import '../market_look.dart';
import '../providers/market_data_providers.dart';

/// 관심. 누르면 바로 바뀌고 요청이 실패하면 되돌린다.
class HeartButton extends ConsumerWidget {
  const HeartButton(this.item, {super.key, required this.size, this.onDone});

  /// 서버에서 받은 글. 눌러서 바뀐 것은 여기에서 더한다.
  final MarketItem item;
  final double size;

  /// 서버가 받은 뒤에 부른다.
  final VoidCallback? onDone;

  Future<void> _toggle(BuildContext context, WidgetRef ref, bool liked) async {
    AppHaptics.light();
    if (await attempt(context, () => ref.read(marketLikesProvider.notifier).set(item.id, liked: liked))) {
      if (context.mounted) onDone?.call();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isLiked = ref.watchLikes(item).liked;
    return Semantics(
      button: true,
      toggled: isLiked,
      label: '${item.title} 관심',
      excludeSemantics: true,
      onTap: () => _toggle(context, ref, !isLiked),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _toggle(context, ref, !isLiked),
        child: SizedBox.square(
          dimension: MarketSize.touch,
          child: Center(
            // 바뀔 때 톡 커진다
            child: TweenAnimationBuilder<double>(
              key: ValueKey(isLiked),
              tween: Tween(begin: AppMotion.selectFrom, end: 1),
              duration: AppMotion.of(context, AppMotion.select),
              curve: AppMotion.spring,
              builder: (_, scale, child) => Transform.scale(scale: scale, child: child),
              child: LineIcon(
                heartPath,
                size: size,
                color: isLiked ? context.colors.fgBrand : context.colors.fgSubtle,
                filled: isLiked,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
