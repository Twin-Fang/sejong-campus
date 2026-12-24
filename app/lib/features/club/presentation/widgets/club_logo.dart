import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/club.dart';

/// 로고. 아직 올리지 않았으면 이름 첫 글자를 보인다.
class ClubLogo extends StatelessWidget {
  const ClubLogo({super.key, required this.name, required this.logo, this.size = 48});

  final String name;
  final ClubImage? logo;
  final double size;

  @override
  Widget build(BuildContext context) {
    // 큰 글자에서도 동그라미 밖으로 잘리지 않게 줄인다
    final letter = Padding(
      padding: EdgeInsets.all(size / 8),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(name.characters.first, style: Theme.of(context).textTheme.titleLarge),
      ),
    );
    final logo = this.logo;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(shape: BoxShape.circle, color: context.colors.bgNeutralWeak),
        child: logo == null
            ? letter
            : Image.network(logo.url, width: size, height: size, fit: BoxFit.cover, errorBuilder: (_, _, _) => letter),
      ),
    );
  }
}
