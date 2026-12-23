import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../theme/app_colors.dart';
import '../theme/app_haptics.dart';
import '../theme/drop_motion.dart';
import 'search_drop.dart';

/// 이보다 멀리 끌고 가서 떼면 열지 않는다.
const _cancelDistance = 70.0;

/// 방울이 손가락 쪽으로 늘어나는 가장 먼 거리.
const _maxPull = 34.0;

/// 하단 탭 가운데의 큰 돋보기. 누르고 있으면 방울이 손가락 쪽으로 늘어나고, 떼면 [onOpen]에 가운데 자리를 준다.
class SearchButton extends StatefulWidget {
  const SearchButton({super.key, required this.onOpen, required this.hidden});

  final ValueChanged<Offset> onOpen;

  /// 검색 화면이 열려 있는 동안에는 그 화면이 물방울을 이어서 그린다.
  final bool hidden;

  @override
  State<SearchButton> createState() => _SearchButtonState();
}

class _SearchButtonState extends State<SearchButton> with SingleTickerProviderStateMixin {
  static const _center = Offset(searchDropRadius, searchDropRadius);

  late final _settle = AnimationController(vsync: this, duration: DropMotion.settle);
  final _pull = ValueNotifier(Offset.zero);
  int? _pointer;

  @override
  void dispose() {
    _settle.dispose();
    _pull.dispose();
    super.dispose();
  }

  void _down(PointerDownEvent event) {
    if (_pointer != null) return;
    _pointer = event.pointer;
    _settle.reset();
    _pull.value = Offset.zero;
    AppHaptics.light();
  }

  void _move(PointerMoveEvent event) {
    if (event.pointer != _pointer || MediaQuery.disableAnimationsOf(context)) return;
    final to = event.localPosition - _center;
    _pull.value = Offset.fromDirection(to.direction, _maxPull * (1 - math.exp(-to.distance / 50)));
  }

  void _release(PointerEvent event) {
    if (event.pointer != _pointer) return;
    _pointer = null;
    if (_pull.value != Offset.zero) _settle.forward(from: 0);
    if (event is PointerUpEvent && (event.localPosition - _center).distance < _cancelDistance) _open();
  }

  void _open() => widget.onOpen((context.findRenderObject()! as RenderBox).localToGlobal(_center));

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: '검색',
    onTap: _open,
    child: TouchRipples(
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: _down,
        onPointerMove: _move,
        onPointerUp: _release,
        onPointerCancel: _release,
        child: CustomPaint(
          size: const Size.square(searchDropRadius * 2),
          painter: _BeadPainter(_pull, _settle, context.colors, widget.hidden),
        ),
      ),
    ),
  );
}

class _BeadPainter extends CustomPainter {
  _BeadPainter(this.pull, this.settle, this.colors, this.hidden) : super(repaint: Listenable.merge([pull, settle]));

  final ValueNotifier<Offset> pull;
  final AnimationController settle;
  final AppColors colors;
  final bool hidden;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    // 탭 줄의 선이 단추에 닿지 않게 둘레를 비운다
    canvas.drawCircle(center, searchDropRadius + 5, Paint()..color = colors.bgDefault);
    if (hidden) return;
    var stretch = pull.value, sway = 0.0;
    if (settle.value > 0) {
      final s = settle.value * DropMotion.settle.inMilliseconds / 1000;
      stretch = settle.isCompleted ? Offset.zero : stretch * (math.exp(-7 * s) * math.cos(24 * s));
      sway = settle.isCompleted ? 0 : 2.6 * math.exp(-5 * s) * math.sin(20 * s);
    }
    canvas.drawPath(beadPath(center, stretch, sway), Paint()..color = colors.fgBrand);
    paintSearchIcon(canvas, center + stretch * .35, searchDropRadius, AppColors.onSolid);
  }

  @override
  bool shouldRepaint(_BeadPainter old) => old.colors != colors || old.hidden != hidden;
}
