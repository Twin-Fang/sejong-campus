import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/app_colors.dart';

/// 칸 없이 그리는 아이콘. [path]는 웹의 24x24 SVG 선(d)이다.
class LineIcon extends StatelessWidget {
  const LineIcon(this.path, {super.key, this.size = 24, this.color, this.filled = false});

  final String path;
  final double size;
  final Color? color;

  /// 고른 상태처럼 안을 채워 그릴 때.
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.string(
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="${filled ? '#000' : 'none'}" stroke="#000" '
      'stroke-width="2" '
      'stroke-linecap="round" stroke-linejoin="round"><path d="$path"/></svg>',
      width: size,
      height: size,
      excludeFromSemantics: true,
      colorFilter: ColorFilter.mode(color ?? context.colors.fgNeutral, BlendMode.srcIn),
    );
  }
}
