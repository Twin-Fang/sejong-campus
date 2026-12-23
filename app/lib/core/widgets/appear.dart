import 'dart:async';

import 'package:flutter/widgets.dart';

import '../theme/app_motion.dart';

/// 처음 나타날 때 살짝 올라오며 진해진다. [order]만큼 늦게 시작해 차례로 나타난다.
class Appear extends StatefulWidget {
  const Appear({super.key, required this.child, this.order = 0});

  final Widget child;
  final int order;

  @override
  State<Appear> createState() => _AppearState();
}

class _AppearState extends State<Appear> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this, duration: AppMotion.normal);
  late final _curve = CurvedAnimation(parent: _controller, curve: AppMotion.enter);
  Timer? _delay;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else {
      _delay = Timer(AppMotion.stagger * widget.order, _controller.forward);
    }
  }

  @override
  void dispose() {
    _delay?.cancel();
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _curve,
    child: AnimatedBuilder(
      animation: _curve,
      builder: (_, child) => Transform.translate(offset: Offset(0, AppMotion.rise * (1 - _curve.value)), child: child),
      child: widget.child,
    ),
  );
}
