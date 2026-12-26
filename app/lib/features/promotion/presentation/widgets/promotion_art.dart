import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../intro/presentation/widgets/intro_art.dart';
import '../../domain/entities/promotion.dart';

const _smallSize = 76.0;

/// 이벤트의 그림. 관리자가 올리지 않았으면 캐릭터를 보인다. 옆의 글이 같은 내용이라 화면 낭독기가 읽지 않는다.
/// [small]이면 목록의 네모난 그림이고, 아니면 폭을 채운다.
class PromotionArt extends StatelessWidget {
  const PromotionArt(this.promotion, {super.key, this.small = false});

  final PromotionSummary promotion;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final (letters, color) = switch (promotion.kind) {
      PromotionKind.raffle => ('SJ', AppColors.artPink),
      PromotionKind.firstCome => ('GE', AppColors.artBlue),
      PromotionKind.credit => ('N', AppColors.artGreen),
    };
    final art = LayoutBuilder(
      builder: (context, box) {
        final letterArt = Center(child: LetterRow(letters, height: box.maxWidth * (small ? .46 : .36)));
        final url = promotion.imageUrl;
        return ColoredBox(
          color: color,
          child: url == null
              ? letterArt
              : Image.network(
                  url,
                  width: box.maxWidth,
                  height: box.maxHeight,
                  fit: BoxFit.cover,
                  cacheWidth: (box.maxWidth * MediaQuery.devicePixelRatioOf(context)).round(),
                  excludeFromSemantics: true,
                  errorBuilder: (_, _, _) => letterArt,
                ),
        );
      },
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(small ? AppRadius.r3 : AppRadius.r4),
      child: small ? SizedBox.square(dimension: _smallSize, child: art) : AspectRatio(aspectRatio: 2, child: art),
    );
  }
}
