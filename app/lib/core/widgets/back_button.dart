import 'package:flutter/material.dart';

import 'line_icon.dart';

const _backPath = 'M15 5l-7 7 7 7';

/// iOS 모양(<)의 뒤로 가기. 뒤로 가는 모든 화면이 이것을 쓴다.
class AppBackButton extends StatelessWidget {
  const AppBackButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) =>
      IconButton(tooltip: '뒤로', onPressed: onPressed, icon: const LineIcon(_backPath, size: 26));
}
