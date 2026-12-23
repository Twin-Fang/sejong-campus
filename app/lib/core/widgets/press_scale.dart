import 'package:flutter/widgets.dart';

import '../theme/app_motion.dart';

const _pressed = .97;

/// 누르는 동안 살짝 작아진다. 누르기는 [child]가 그대로 받는다.
class PressScale extends StatefulWidget {
  const PressScale({super.key, required this.child, this.enabled = true});

  final Widget child;
  final bool enabled;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;

  void _set(bool down) {
    if (_down != down) setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _set(widget.enabled),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _down ? _pressed : 1,
        duration: AppMotion.of(context, AppMotion.press),
        curve: AppMotion.standard,
        child: widget.child,
      ),
    );
  }
}
