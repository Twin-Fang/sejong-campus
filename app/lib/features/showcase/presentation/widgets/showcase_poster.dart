import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/press_scale.dart';
import '../../domain/entities/showcase.dart';

/// 세종캠퍼스가 운영하지 않는다는 안내. 목록과 소개에 보인다.
const showcaseDisclaimer = '세종캠퍼스가 만든 서비스가 아니에요';

const posterImageRatio = 16 / 10;

/// `#RRGGBB`를 색으로 바꾼다. 모양이 틀리면 검정이다.
Color showcaseColor(String hex) => Color(0xFF000000 | (int.tryParse(hex.replaceFirst('#', ''), radix: 16) ?? 0));

/// 서비스의 색으로 칠한 포스터. 글자색은 배경 밝기에 맞춘다. 유료로 올린 것이면 [ad]로 "광고"를 붙인다.
class ShowcasePoster extends StatelessWidget {
  const ShowcasePoster({super.key, required this.showcase, this.ad = false, this.onTap});

  final Showcase showcase;
  final bool ad;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final background = showcaseColor(showcase.color);
    final foreground = ThemeData.estimateBrightnessForColor(background) == Brightness.dark
        ? AppColors.onSolid
        : AppColors.light.fgNeutral;
    final imageUrl = showcase.imageUrl;
    return PressScale(
      enabled: onTap != null,
      child: Semantics(
        button: onTap != null,
        child: Material(
          color: background,
          borderRadius: BorderRadius.circular(AppRadius.r4),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (imageUrl != null)
                  AspectRatio(
                    aspectRatio: posterImageRatio,
                    // 이미지를 못 받아도 색 포스터로 읽힌다
                    child: Image.network(imageUrl, fit: BoxFit.cover, errorBuilder: (_, _, _) => const SizedBox()),
                  ),
                Padding(
                  padding: const EdgeInsets.all(AppSpace.s20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppSpace.s4,
                    children: [
                      if (ad) const _AdBadge(),
                      Text(keepWords(showcase.name), style: textTheme.headlineSmall?.copyWith(color: foreground)),
                      Text(keepWords(showcase.summary), style: textTheme.bodyLarge?.copyWith(color: foreground)),
                      Text(
                        '${showcase.category.label} · ${showcase.maker}',
                        style: textTheme.bodyMedium?.copyWith(color: foreground),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 어떤 포스터 색 위에서도 읽히게 바탕색을 깐다.
class _AdBadge extends StatelessWidget {
  const _AdBadge();

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: ShapeDecoration(color: context.colors.bgFloating, shape: const StadiumBorder()),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s10, vertical: AppSpace.s2),
      child: Text('광고', style: Theme.of(context).textTheme.labelSmall?.copyWith(color: context.colors.fgNeutral)),
    ),
  );
}
