import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../domain/entities/game.dart';
import 'food_arts.dart';

const _width = 160.0;
const _height = 150.0;

// 색을 뺀 그림
const _gray = ColorFilter.matrix([
  .2126,
  .7152,
  .0722,
  0,
  0,
  .2126,
  .7152,
  .0722,
  0,
  0,
  .2126,
  .7152,
  .0722,
  0,
  0,
  0,
  0,
  0,
  1,
  0,
]);

/// 게임마다의 그림. 처음 화면과 채팅방의 카드가 같이 쓴다. [isResting]이면 색을 빼고 흐리게 보인다.
class GameFigure extends StatelessWidget {
  const GameFigure(this.game, {super.key, this.height = _height, this.isResting = false});

  final GameType game;
  final double height;
  final bool isResting;

  @override
  Widget build(BuildContext context) {
    final picture = SvgPicture.string(
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 $_width $_height">${_arts[game]}</svg>',
      width: height * _width / _height,
      height: height,
      excludeFromSemantics: true,
    );
    return isResting
        ? Opacity(
            opacity: .25,
            child: ColorFiltered(colorFilter: _gray, child: picture),
          )
        : picture;
  }
}

// 웹의 Figure.tsx와 같은 그림이다
final _arts = {
  GameType.lunch: '<g transform="translate(18 18) rotate(8 60 60) scale(1.2)">${foodArts['BIBIMBAP']}</g>',
  GameType.ladder:
      '<path d="M35 14v122M75 14v122M115 14v122M35 48h40M75 78h40M35 106h40" fill="none" stroke="#fff" stroke-width="7" stroke-linecap="round"/>'
      '<path d="M35 14v34h40v30h40v58" fill="none" stroke="#c3002f" stroke-width="7" stroke-linecap="round" stroke-linejoin="round"/>'
      '<circle cx="115" cy="136" r="9" fill="#c3002f"/>',
  GameType.wheel:
      '<circle cx="115" cy="83" r="79" fill="#fff"/>'
      '<g transform="translate(115 83)">'
      '<path d="M0 0V-73A73 73 0 0 1 63.22-36.5Z" fill="#f7ccd5"/><path d="M0 0 63.22-36.5A73 73 0 0 1 63.22 36.5Z" fill="#cfe0fa"/>'
      '<path d="M0 0 63.22 36.5A73 73 0 0 1 0 73Z" fill="#bfeedd"/><path d="M0 0V73A73 73 0 0 1-63.22 36.5Z" fill="#fbe08a"/>'
      '<path d="M0 0-63.22 36.5A73 73 0 0 1-63.22-36.5Z" fill="#ddd3fb"/><path d="M0 0-63.22-36.5A73 73 0 0 1 0-73Z" fill="#d9dde3"/></g>'
      '<path transform="translate(103.86 5.14) scale(.857)" d="M13 33 2.5 12a11.5 11.5 0 1 1 21 0Z" fill="#c3002f"/>',
};
