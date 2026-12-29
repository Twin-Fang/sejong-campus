import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

const _channel = MethodChannel('sejongcampus/device');

/// [child]가 있는 동안 밝기는 그대로 두고 화면이 꺼지지 않게 한다. 앱이 뒤로 가면 휴대폰이 알아서 푼다.
class KeepAwake extends StatefulWidget {
  const KeepAwake({super.key, required this.child});

  final Widget child;

  @override
  State<KeepAwake> createState() => _KeepAwakeState();
}

class _KeepAwakeState extends State<KeepAwake> {
  // 채팅에서 다른 방을 또 열면 둘이 겹친다
  static int _count = 0;

  @override
  void initState() {
    super.initState();
    if (_count++ == 0) _set(true);
  }

  @override
  void dispose() {
    if (--_count == 0) _set(false);
    super.dispose();
  }

  void _set(bool isOn) => unawaited(_channel.invokeMethod<void>('setAwake', isOn));

  @override
  Widget build(BuildContext context) => widget.child;
}
