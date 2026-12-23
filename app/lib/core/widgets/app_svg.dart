import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/app_colors.dart';

/// 웹에서 옮긴 그림. 검정 선은 [color]로, 크림슨은 지금 테마의 대표색으로 바꿔 그린다.
class AppSvg extends StatelessWidget {
  const AppSvg(this.asset, {super.key, required this.height, this.color, this.semanticsLabel});

  final String asset;
  final double height;
  final Color? color;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return SvgPicture.asset(
      asset,
      height: height,
      semanticsLabel: semanticsLabel,
      excludeFromSemantics: semanticsLabel == null,
      colorMapper: _ThemeColorMapper(line: color ?? colors.fgNeutral, brand: colors.fgBrand),
    );
  }
}

class _ThemeColorMapper extends ColorMapper {
  const _ThemeColorMapper({required this.line, required this.brand});

  final Color line;
  final Color brand;

  @override
  Color substitute(String? id, String elementName, String attributeName, Color color) {
    if (color == const Color(0xFF000000)) return line;
    if (color == AppColors.light.fgBrand) return brand;
    return color;
  }

  // 그림 캐시가 이 값으로 갈리므로, 테마가 바뀌면 다시 그리게 색으로 비교한다
  @override
  bool operator ==(Object other) => other is _ThemeColorMapper && other.line == line && other.brand == brand;

  @override
  int get hashCode => Object.hash(line, brand);
}
