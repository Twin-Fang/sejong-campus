import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';

/// 단체의 동그란 로고. 아직 없으면 이름 첫 글자를 보인다. 학생의 네모난 캐릭터와 모양으로 구별한다.
class OfficialLogo extends StatelessWidget {
  const OfficialLogo({super.key, required this.name, required this.url, required this.size});

  final String name;
  final String? url;
  final double size;

  @override
  Widget build(BuildContext context) {
    final letter = Text(
      name.characters.first,
      // 동그라미의 크기가 정해져 있어 글자를 더 키우면 잘린다
      textScaler: TextScaler.noScaling,
      style: TextStyle(fontSize: size * .44, height: 1, fontWeight: AppFont.extraBold, color: AppColors.onSolid),
    );
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(shape: BoxShape.circle, color: context.colors.fgBrand),
        child: url == null
            ? letter
            : Image.network(url!, width: size, height: size, fit: BoxFit.cover, errorBuilder: (_, _, _) => letter),
      ),
    );
  }
}

/// 세종캠퍼스가 확인한 단체라는 표시.
class OfficialMark extends StatelessWidget {
  const OfficialMark({super.key, this.size = 16});

  final double size;

  @override
  Widget build(BuildContext context) => SvgPicture.string(
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">'
    '<path fill="#${(context.colors.fgBrand.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}" d="m12 1.5 2.9 2.2 3.6-.2 1 3.5 3 2'
    '-1.2 3.4 1.2 3.4-3 2-1 3.5-3.6-.2L12 23.3l-2.9-2.2-3.6.2-1-3.5-3-2 1.2-3.4L1.5 9l3-2 1-3.5 3.6.2Z"/>'
    '<path fill="none" stroke="#fff" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round" '
    'd="m7.8 12.3 2.9 2.9 5.5-5.7"/></svg>',
    width: size,
    height: size,
    semanticsLabel: '공식 계정',
  );
}

/// 단체의 이름과 공식 표시. 이름이 길면 이름만 줄인다.
class OfficialName extends StatelessWidget {
  const OfficialName(this.name, {super.key, this.style, this.markSize = 16, this.maxLines = 1});

  final String name;
  final TextStyle? style;
  final double markSize;
  final int? maxLines;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 4,
    children: [
      Flexible(
        child: Text(name, maxLines: maxLines, overflow: maxLines == null ? null : TextOverflow.ellipsis, style: style),
      ),
      OfficialMark(size: markSize),
    ],
  );
}
