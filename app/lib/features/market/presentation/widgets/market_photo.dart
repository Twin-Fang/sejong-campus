import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../domain/entities/market_item.dart';
import '../market_labels.dart';

/// 글의 네모난 첫 사진. 사진이 없으면 종류의 그림을 둔다. [size]가 없으면 부모의 폭에 맞춘다.
class MarketPhoto extends StatelessWidget {
  const MarketPhoto(this.item, {super.key, this.size, this.url, this.faded = false});

  final MarketItem item;
  final double? size;

  /// 상세의 첫 사진. 목록에서 받은 글에는 [item]에 들어 있다.
  final String? url;

  /// 끝난 글이라 흐리게 보인다.
  final bool faded;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final icon = Center(child: LineIcon(item.type.icon, size: 26, color: faded ? colors.fgSubtle : colors.fgNeutral));
    final url = this.url ?? item.imageUrl;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.r3),
      child: SizedBox(
        width: size,
        child: AspectRatio(
          aspectRatio: 1,
          child: ColoredBox(
            color: colors.bgNeutralWeak,
            child: url == null
                ? icon
                : LayoutBuilder(
                    builder: (context, constraints) => Image.network(
                      url,
                      fit: BoxFit.cover,
                      opacity: faded ? const AlwaysStoppedAnimation(.5) : null,
                      // 원본 크기로 풀면 목록에서 메모리를 많이 쓴다
                      cacheWidth: (constraints.maxWidth * MediaQuery.devicePixelRatioOf(context)).round(),
                      excludeFromSemantics: true,
                      errorBuilder: (_, _, _) => icon,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
