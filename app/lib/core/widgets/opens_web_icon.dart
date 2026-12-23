import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'line_icon.dart';

const _path = 'M14 5h5v5M19 5l-8 8M18 14v4a1 1 0 0 1-1 1H6a1 1 0 0 1-1-1V7a1 1 0 0 1 1-1h4';

/// 누르면 앱이 아니라 웹에서 열린다는 표시.
class OpensWebIcon extends StatelessWidget {
  const OpensWebIcon({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '웹에서 열려요',
    child: LineIcon(_path, size: size, color: context.colors.fgSubtle),
  );
}
