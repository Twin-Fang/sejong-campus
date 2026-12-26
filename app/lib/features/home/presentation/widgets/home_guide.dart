import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/settings/app_settings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../auth/presentation/providers/me_provider.dart';

/// 아직 홈을 꾸미지 않은 학생에게 한 번 알린다. 새 기능 말풍선이 떠 있으면 그것을 닫은 뒤에 보인다.
class HomeGuide extends ConsumerWidget {
  const HomeGuide({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(meProvider).value;
    final settings = ref.watch(appSettingsProvider);
    if (me == null || me.homeLayout != null) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) =>
          settings.homeGuide && !settings.menuTip ? _guide(context, settings) : const SizedBox.shrink(),
    );
  }

  Widget _guide(BuildContext context, AppSettings settings) {
    final textTheme = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: context.colors.bgBasement, width: 8)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.s20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(keepWords('홈을 내게 맞게 바꿔 보세요'), style: textTheme.titleLarge),
            const SizedBox(height: AppSpace.s4),
            Text(keepWords('볼 소식과 바로가기, 순서를 고를 수 있어요.'), style: textTheme.bodyMedium),
            const SizedBox(height: AppSpace.s12),
            Row(
              spacing: AppSpace.s16,
              children: [
                AppButton(
                  label: '꾸미기',
                  neutral: true,
                  compact: true,
                  onPressed: () {
                    settings.closeHomeGuide();
                    context.push('/home/edit');
                  },
                ),
                AppLinkButton(label: '닫기', onPressed: settings.closeHomeGuide),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
