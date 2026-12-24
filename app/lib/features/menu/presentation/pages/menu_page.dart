import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/settings/app_settings.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_row.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../settings/presentation/pages/settings_page.dart';
import '../../domain/entities/app_feature.dart';
import '../open_feature.dart';

/// 앱과 웹의 모든 기능을 묶음으로 보이는 전체 메뉴.
class MenuPage extends ConsumerStatefulWidget {
  const MenuPage({super.key});

  @override
  ConsumerState<MenuPage> createState() => _MenuPageState();
}

class _MenuPageState extends ConsumerState<MenuPage> {
  late final _settings = ref.read(appSettingsProvider);
  late final _badge = _settings.menuBadge;

  @override
  void dispose() {
    // 한 번 보고 나가면 새 기능 안내를 거둔다. 화면을 걷는 중에는 알릴 수 없어 뒤로 미룬다
    Future.microtask(_settings.seeNewMenu);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final showBadge = _badge;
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
                badge: showBadge && feature.isNew ? '새로 나왔어요' : null,
                onTap: () => openFeature(context, ref, feature),
              ),
          ],
        ],
      ),
    );
  }
}
