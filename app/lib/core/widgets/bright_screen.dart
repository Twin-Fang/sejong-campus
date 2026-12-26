import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

const _channel = MethodChannel('sejongcampus/device');

/// [child]가 보이는 동안 화면을 가장 밝게 하고 꺼지지 않게 한다.
/// 사라지거나, 다른 화면에 가려지거나, 앱이 뒤로 가면 원래대로 되돌린다.
class BrightScreen extends StatefulWidget {
  const BrightScreen({super.key, required this.child});

  final Widget child;

  @override
  State<BrightScreen> createState() => _BrightScreenState();
}

class _BrightScreenState extends State<BrightScreen> {
  // 같은 화면이 위에 또 쌓이면 둘이 함께 켠다. 하나가 끄더라도 다른 하나가 보이면 그대로 둔다
  static int _shownCount = 0;

  bool _isOn = false;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onStateChange: (_) => _update());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _update();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _set(false);
    super.dispose();
  }

  void _update() =>
      _set(TickerMode.valuesOf(context).enabled && WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed);

  void _set(bool isOn) {
    if (_isOn == isOn) return;
    _isOn = isOn;
    final wasBright = _shownCount > 0;
    _shownCount += isOn ? 1 : -1;
    if (wasBright != _shownCount > 0) unawaited(_channel.invokeMethod<void>('setBright', isOn));
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
