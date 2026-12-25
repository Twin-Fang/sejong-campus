import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/search_text.dart';
import '../../../../core/settings/app_settings.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_row.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../settings/presentation/pages/settings_page.dart';
import '../../domain/entities/app_feature.dart';
import '../open_feature.dart';

/// 모든 기능을 묶음으로 보이는 전체 메뉴. 위의 칸에 적으면 이름, 설명, 찾는 말로 거른다.
class MenuPage extends ConsumerStatefulWidget {
  const MenuPage({super.key});

  @override
  ConsumerState<MenuPage> createState() => _MenuPageState();
}

class _MenuPageState extends ConsumerState<MenuPage> {
  late final _settings = ref.read(appSettingsProvider);
  late final _badge = _settings.menuBadge;
  String _query = '';

  @override
  void dispose() {
    // 한 번 보고 나가면 새 기능 안내를 거둔다. 화면을 걷는 중에는 알릴 수 없어 뒤로 미룬다
    Future.microtask(_settings.seeNewMenu);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final showBadge = _badge;
    final textTheme = Theme.of(context).textTheme;
    final matches = searchMatcher(_query);
    final groups = [
      for (final MapEntry(key: title, value: features) in menuGroups.entries)
        if (features.where((one) => matches([one.label, one.about, one.keywords])).toList() case final found
            when found.isNotEmpty)
          (title, found),
    ];
    return BackScaffold(
      title: '전체 메뉴',
      body: ListView(
        padding: const EdgeInsets.only(bottom: AppSpace.s32),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, 0),
            child: AppTextField(
              hint: '하고 싶은 일을 적어 보세요',
              textInputAction: TextInputAction.search,
              onChanged: (text) => setState(() => _query = text),
            ),
          ),
          if (groups.isEmpty)
            Padding(
              padding: const EdgeInsets.all(AppSpace.s32),
              child: Column(
                spacing: AppSpace.s8,
                children: [
                  Text('맞는 기능을 찾지 못했어요', textAlign: TextAlign.center, style: textTheme.titleLarge),
                  Text(
                    keepWords('다른 낱말로 찾거나 질문해 보세요. 기능 안내만 받으면 크레딧을 돌려드려요.'),
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium,
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpace.s12),
                    child: AppButton(
                      label: '적은 말로 질문하기',
                      neutral: true,
                      compact: true,
                      onPressed: () => context.push('${Uri(path: '/search', queryParameters: {'q': _query.trim()})}'),
                    ),
                  ),
                ],
              ),
            ),
          for (final (index, (title, features)) in groups.indexed) ...[
            SettingsHeading(title, divided: index > 0),
            for (final feature in features)
              AppRow(
                icon: feature.icon,
                label: feature.label,
                description: feature.about,
                badge: showBadge && feature.isNew ? '새로 나왔어요' : null,
                onTap: () => openFeature(context, ref, feature),
              ),
          ],
        ],
      ),
    );
  }
}
