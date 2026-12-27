import 'package:flutter/material.dart';

// 시작 화면과 같은 캐릭터 그림(assets/splash)을 쓴다. 그림은 모두 가로세로 336이다
const _art = 336.0;

String introArt(String name) => 'assets/splash/$name.webp';

/// 글자 그림에서 글자가 있는 가로 구간.
const _letterEdges = {'S': (23, 312), 'E': (23, 313), 'J': (29, 297), 'O': (9, 324), 'N': (5, 327), 'G': (7, 325)};

/// 낱말의 첫 글자 자리에 놓는 캐릭터. 양옆 여백을 잘라 낸다.
class LetterArt extends StatelessWidget {
  const LetterArt(this.letter, {super.key, required this.height});

  final String letter;
  final double height;

  @override
  Widget build(BuildContext context) {
    final (left, right) = _letterEdges[letter]!;
    final scale = height / _art;
    return SizedBox(
      width: (right - left) * scale,
      height: height,
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.topLeft,
          maxWidth: height,
          minWidth: height,
          child: Transform.translate(
            offset: Offset(-left * scale, 0),
            child: Image.asset(introArt(letter), width: height, height: height, excludeFromSemantics: true),
          ),
        ),
      ),
    );
  }
}

/// 정문과 공. 같은 크기의 그림에서 따낸 것이라 겹치면 홈의 로고와 같은 모양이 된다.
class GateArt extends StatelessWidget {
  const GateArt({super.key, this.ball = Offset.zero, this.turns = 0});

  /// 공이 제자리에서 비켜난 거리(그림 너비에 대한 비율)와 돌아간 바퀴.
  final Offset ball;
  final double turns;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    clipBehavior: Clip.none,
    children: [
      Image.asset(introArt('gate'), excludeFromSemantics: true),
      FractionalTranslation(
        translation: ball,
        // 공의 가운데(69.5, 217.5)를 축으로 구른다
        child: Transform.rotate(
          angle: turns * 6.283185,
          alignment: const Alignment(69.5 / _art * 2 - 1, 217.5 / _art * 2 - 1),
          child: Image.asset(introArt('ball'), excludeFromSemantics: true),
        ),
      ),
    ],
  );
}

/// 나란히 선 캐릭터들. 하나씩 번갈아 기울인다. 옆의 글을 꾸밀 뿐이라 화면 낭독기가 읽지 않는다.
class LetterRow extends StatelessWidget {
  const LetterRow(this.letters, {super.key, required this.height});

  static const _left = -.12, _right = .16;

  /// 한 글자가 캐릭터 하나다.
  final String letters;
  final double height;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final (index, letter) in letters.split('').indexed)
        Transform.rotate(
          angle: index.isEven ? _left : _right,
          child: LetterArt(letter, height: height),
        ),
    ],
  );
}
