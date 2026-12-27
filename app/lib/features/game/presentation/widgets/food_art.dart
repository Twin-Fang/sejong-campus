import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../domain/entities/game.dart';
import 'food_arts.dart';
import 'game_colors.dart';

const _size = 76.0;
const _radius = 18.0;

/// 음식 하나의 그림. 올린 그림, 그려 둔 그림, 뚜껑 덮은 접시의 차례로 보인다. 이름은 옆에 글로 있어 읽지 않는다.
class FoodArt extends StatelessWidget {
  const FoodArt(this.food, {super.key});

  final Food food;

  @override
  Widget build(BuildContext context) {
    final drawn = SvgPicture.string(
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100">'
      '${foodArts[food.art] ?? lidArt(lidColors[food.tone % lidColors.length])}</svg>',
      width: _size,
      height: _size,
      excludeFromSemantics: true,
    );
    final url = food.imageUrl;
    if (url == null) return drawn;
    return ClipRRect(
      borderRadius: BorderRadius.circular(_radius),
      child: Image.network(
        url,
        width: _size,
        height: _size,
        fit: BoxFit.cover,
        cacheWidth: (_size * MediaQuery.devicePixelRatioOf(context)).round(),
        gaplessPlayback: true,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => drawn,
      ),
    );
  }
}
