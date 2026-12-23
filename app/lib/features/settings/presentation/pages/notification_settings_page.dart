import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/push/push_device.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_row.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_snack_bar.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../domain/entities/notification_settings.dart';
import '../providers/notification_settings_provider.dart';
import '../widgets/keyword_editor.dart';
import 'settings_page.dart';

/// 알림을 전체와 종류별로 켜고 끈다.
class NotificationSettingsPage extends ConsumerWidget {
  const NotificationSettingsPage({super.key});

  /// 저장했으면 true다.
  Future<bool> _change(BuildContext context, Future<void> change) async {
    try {
      await change;
      return true;
    } catch (error) {
      AppHaptics.error();
      if (context.mounted) showNotice(context, errorMessageOf(error));
      return false;
    }
  }

  Future<void> _allow(BuildContext context, WidgetRef ref) async {
    final allowed = await ref.read(pushDeviceProvider).askPermission();
    if (!context.mounted) return;
    ref.invalidate(pushAllowedProvider);
    if (!allowed) showNotice(context, '휴대폰 설정에서 세종캠퍼스 알림을 켜 주세요.');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(notificationSettingsProvider);
    final settings = async.isReloading ? null : async.value;
    return BackScaffold(
      title: '알림',
      body: settings != null
          ? _list(context, ref, settings)
          : async.hasError && !async.isLoading
          ? MessageView(
              message: errorMessageOf(async.error!),
              actionLabel: '다시 시도하기',
              onAction: () => ref.invalidate(notificationSettingsProvider),
            )
          : const Padding(
              padding: EdgeInsets.all(AppSpace.s20),
              child: Column(
                spacing: AppSpace.s16,
                children: [Skeleton(height: 40), Skeleton(height: 40), Skeleton(height: 40)],
              ),
            ),
    );
  }

  Widget _list(BuildContext context, WidgetRef ref, NotificationSettings settings) {
    final notifier = ref.read(notificationSettingsProvider.notifier);
    List<Widget> rows(List<NotificationToggle> toggles, Future<void> Function(String code, bool enabled) change) => [
      for (final toggle in toggles) ...[
        AppSwitchRow(
          label: toggle.label,
          value: toggle.enabled,
          onChanged: settings.enabled ? (enabled) => _change(context, change(toggle.code, enabled)) : null,
        ),
        if (toggle.code == NotificationSettings.keywordCode)
          KeywordEditor(
            keywords: settings.keywords,
            enabled: settings.enabled && toggle.enabled,
            onChanged: (keywords) => _change(context, notifier.setKeywords(keywords)),
          ),
      ],
    ];
    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpace.s32),
      children: [
        if (ref.watch(pushAllowedProvider).value == false)
          AppRow(label: '휴대폰 알림이 꺼져 있어요', value: '켜기', onTap: () => _allow(context, ref)),
        AppSwitchRow(
          label: '전체 알림',
          value: settings.enabled,
          onChanged: (enabled) => _change(context, notifier.setEnabled(enabled)),
        ),
        for (final MapEntry(key: group, value: toggles) in settings.groups.entries) ...[
          SettingsHeading(group),
          ...rows(toggles, notifier.setOption),
        ],
        const SettingsHeading('새 소식을 받을 분야'),
        ...rows(settings.interests, notifier.setInterest),
      ],
    );
  }
}
