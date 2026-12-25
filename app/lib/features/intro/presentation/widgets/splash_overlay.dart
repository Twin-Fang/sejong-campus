import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_space.dart';

const _letters = ['S', 'E', 'J', 'O', 'N', 'G'];
const _letterSize = 66.0;
const _letterStep = 60.0; // 그림 좌우에 여백이 있어 칸보다 좁게 놓는다
const _width = _letterStep * 5 + _letterSize;
const _height = 260.0;
const _gateSize = 168.0;
const _dropHeight = 170.0; // 글자가 처음 떨어지는 높이

String _art(String name) => 'assets/splash/$name.webp';

/// 앱을 켤 때 SEJONG 글자들이 튀어 와 한 줄로 모이고, 정문이 올라오면 공이 굴러와 그 앞에 앉는다.
/// 그동안 뒤에서는 첫 화면이 자료를 받는다.
class SplashOverlay extends StatefulWidget {
  const SplashOverlay({super.key, required this.child});

  final Widget child;

  @override
  State<SplashOverlay> createState() => _SplashOverlayState();
}

class _SplashOverlayState extends State<SplashOverlay> with SingleTickerProviderStateMixin {
  late final _time = AnimationController(vsync: this, duration: AppMotion.splash)
    ..addStatusListener((status) {
      if (status.isCompleted) setState(() {});
    });
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _time.value = 1;
      return;
    }
    // 그림이 준비되기 전에 움직이면 중간에 불쑥 나타난다
    Future.wait([
      for (final name in [..._letters, 'gate', 'ball']) precacheImage(AssetImage(_art(name)), context),
    ]).whenComplete(() {
      if (mounted) _time.forward();
    });
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  double _part(double begin, double end) {
    final ratio = AppMotion.splash.inMilliseconds / AppMotion.splashMotion.inMilliseconds;
    return Interval(begin, end).transform(min(1, _time.value * ratio));
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (!_time.isCompleted)
          Positioned.fill(
            child: ExcludeSemantics(
              child: FadeTransition(
                opacity: _time.drive(Tween(begin: 1.0, end: 0.0).chain(CurveTween(curve: const Interval(.94, 1)))),
                child: ColoredBox(
                  color: context.colors.bgDefault,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: SizedBox(
                          width: _width,
                          height: _height,
                          child: AnimatedBuilder(
                            animation: _time,
                            builder: (_, _) => Stack(
                              clipBehavior: Clip.none,
                              children: [
                                ..._gate(),
                                for (final (index, letter) in _letters.indexed) _letter(index, letter),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _letter(int index, String letter) {
    final begin = index * .055;
    final p = _part(begin, begin + .36);
    // 두 번 튀며 잦아든다. 바닥에 닿는 순간에는 살짝 눌린다
    final wave = cos(p * pi * 2.5).abs();
    final squash = .18 * (1 - p) * pow(1 - wave, 6);
    // 바깥으로 퍼진 자리에서 제자리로 모인다
    final spread = (index - 2.5) * 90 * (1 - Curves.easeOut.transform(p));
    return Positioned(
      left: index * _letterStep,
      bottom: 0,
      child: Opacity(
        opacity: min(1, p * 5),
        child: Transform.translate(
          offset: Offset(spread, -_dropHeight * (1 - p) * wave),
          child: Transform.scale(
            scaleX: 1 + squash / 2,
            scaleY: 1 - squash,
            alignment: Alignment.bottomCenter,
            child: Image.asset(_art(letter), width: _letterSize, height: _letterSize),
          ),
        ),
      ),
    );
  }

  // 문과 공은 같은 크기의 그림에서 따낸 것이라, 겹쳐 놓으면 원래 자리가 된다
  List<Widget> _gate() {
    final rise = Curves.easeOut.transform(_part(.4, .6));
    final roll = _part(.5, .8);
    Widget layer(String name, Offset offset, double opacity) => Positioned(
      left: (_width - _gateSize) / 2,
      top: 0,
      child: Opacity(
        opacity: opacity,
        child: Transform.translate(
          offset: offset,
          child: Image.asset(_art(name), width: _gateSize, height: _gateSize),
        ),
      ),
    );
    return [
      layer('gate', Offset(0, 24 * (1 - rise)), rise),
      layer('ball', Offset(-220 * (1 - roll), -60 * sin(roll * pi * 2).abs() * (1 - roll / 2)), min(1, roll * 4)),
    ];
  }
}
