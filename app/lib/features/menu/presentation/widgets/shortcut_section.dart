import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_size.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_svg.dart';
import '../../domain/entities/app_feature.dart';
import '../open_feature.dart';

/// 홈의 바로가기 한 줄. 아이콘 아래에 이름을 적는다.
class ShortcutSection extends StatelessWidget {
  const ShortcutSection({super.key, this.features = homeShortcuts});

  final List<AppFeature> features;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      border: Border(top: BorderSide(color: context.colors.bgBasement, width: 8)),
    ),
    padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
    child: ShortcutRow(features: features),
  );
}

/// 바로가기의 아이콘 한 줄.
class ShortcutRow extends StatelessWidget {
  const ShortcutRow({super.key, required this.features});

  final List<AppFeature> features;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12),
    // 칸이 좁아 더 키우면 이름이 한 글자씩 끊긴다
    child: MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [for (final feature in features) Expanded(child: _Shortcut(feature))],
      ),
    ),
  );
}

class _Shortcut extends ConsumerWidget {
  const _Shortcut(this.feature);

  final AppFeature feature;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Semantics(
      button: true,
      child: InkWell(
        onTap: () => openFeature(context, ref, feature),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4, vertical: AppSpace.s12),
          child: Column(
            spacing: AppSpace.s8,
            children: [
              AppSvg(feature.icon, height: AppSize.menuIcon),
              Text(
                keepWords(feature.label),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: context.colors.fgNeutral, fontWeight: AppFont.semibold),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
