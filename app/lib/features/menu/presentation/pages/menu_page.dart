import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_row.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../settings/presentation/pages/settings_page.dart';
import '../../domain/entities/app_feature.dart';
import '../open_feature.dart';

/// 앱과 웹의 모든 기능을 네 묶음으로 보이는 전체 메뉴.
class MenuPage extends ConsumerWidget {
  const MenuPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return BackScaffold(
      title: '전체 메뉴',
      body: ListView(
        padding: const EdgeInsets.only(bottom: AppSpace.s32),
        children: [
          for (final MapEntry(key: title, value: features) in menuGroups.entries) ...[
            SettingsHeading(title),
            for (final feature in features)
              AppRow(
                icon: feature.icon,
                label: feature.label,
                opensWeb: feature.kind == FeatureKind.web,
                onTap: () => openFeature(context, ref, feature),
              ),
          ],
        ],
      ),
    );
  }
}
