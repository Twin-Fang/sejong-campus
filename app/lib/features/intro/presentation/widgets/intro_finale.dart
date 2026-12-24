import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_space.dart';
import 'intro_art.dart';

const _ballAway = -.22; // 처음에 공이 왼쪽으로 떨어져 있는 거리(그림 너비에 대한 비율)
const _gateSize = 270.0;

/// 마지막 장. SEJONG 글자가 모이고, 떨어져 있던 공이 문 앞으로 굴러와 홈의 로고 모양이 된다.
class IntroFinale extends StatefulWidget {
  const IntroFinale({super.key});

  @override
  State<IntroFinale> createState() => IntroFinaleState();
}

class IntroFinaleState extends State<IntroFinale> with TickerProviderStateMixin {
  late final _gather = AnimationController(vsync: this, duration: AppMotion.gather);
  late final _roll = AnimationController(vsync: this, duration: AppMotion.roll);
  final _gate = GlobalKey();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.of(context, AppMotion.gather) == Duration.zero) {
      _gather.value = 1;
    } else {
      _gather.forward();
    }
  }

  @override
  void dispose() {
    _gather.dispose();
    _roll.dispose();
    super.dispose();
  }

  /// 공을 굴려 넣고, 정문 그림이 화면에서 차지하는 자리를 돌려준다.
  Future<Rect?> enter() async {
    await _roll.forward();
    final box = _gate.currentContext?.findRenderObject() as RenderBox?;
    return box == null ? null : box.localToGlobal(Offset.zero) & box.size;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(
              width: 371,
              height: 370,
              child: AnimatedBuilder(
                animation: Listenable.merge([_gather, _roll]),
                builder: (context, _) {
                  final roll = AppMotion.standard.transform(_roll.value);
                  // 공이 구르는 동안 글자는 사라지고 정문과 공만 남는다
                  final leave = 1 - roll;
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      for (final (index, letter) in 'SEJONG'.split('').indexed)
                        () {
                          final begin = index * .1;
                          final p = ((_gather.value - begin) / .5).clamp(0.0, 1.0);
                          return Positioned(
                            left: 2 + index * 61,
                            top: 0,
                            child: Opacity(
                              opacity: min(1, p * 4) * leave,
                              child: Transform.translate(
                                offset: Offset(0, 40 * (1 - AppMotion.bounce.transform(p))),
                                child: Image.asset(introArt(letter), width: 62, height: 62, excludeFromSemantics: true),
                              ),
                            ),
                          );
                        }(),
                      Positioned(
                        left: (371 - _gateSize) / 2,
                        top: 90,
                        width: _gateSize,
                        height: _gateSize,
                        child: GateArt(
                          key: _gate,
                          ball: Offset(_ballAway * (1 - roll), -.12 * sin(roll * pi * 2).abs() * (1 - roll)),
                          turns: roll,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
        FadeTransition(
          opacity: ReverseAnimation(_roll),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s40),
            child: Text(
              keepWords('이제 들어가 볼까요?'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: AppFont.extraBold),
            ),
          ),
        ),
      ],
    );
  }
}
