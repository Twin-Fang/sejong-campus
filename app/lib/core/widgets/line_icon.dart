import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/app_colors.dart';

/// 칸 없이 선만 그리는 아이콘. [path]는 웹의 24x24 SVG 선(d)이다. [filled]면 안도 채운다.
class LineIcon extends StatelessWidget {
  const LineIcon(this.path, {super.key, this.size = 24, this.color, this.filled = false, this.strokeWidth = 2});

  final String path;
  final double size;
  final Color? color;
  final bool filled;

  /// 하단 메뉴에서는 칸의 그림(2.6)과 굵기를 맞춘다.
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.string(
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="${filled ? '#000' : 'none'}" '
      'stroke="#000" stroke-width="$strokeWidth" stroke-linecap="round" stroke-linejoin="round"><path d="$path"/></svg>',
      width: size,
      height: size,
      excludeFromSemantics: true,
      colorFilter: ColorFilter.mode(color ?? context.colors.fgNeutral, BlendMode.srcIn),
    );
  }
}
