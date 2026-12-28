import 'package:flutter/material.dart';

import 'line_icon.dart';

const _backPath = 'M15 5l-7 7 7 7';
const _closePath = 'M5 5l14 14M19 5L5 19';

/// iOS 모양(<)의 뒤로 가기. 뒤로 가는 모든 화면이 이것을 쓴다. [closes]면 닫기(X) 모양이다.
class AppBackButton extends StatelessWidget {
  const AppBackButton({super.key, required this.onPressed, this.closes = false});

  final VoidCallback onPressed;
  final bool closes;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: closes ? '닫기' : '뒤로',
    onPressed: onPressed,
    icon: LineIcon(closes ? _closePath : _backPath, size: 26),
  );
}
