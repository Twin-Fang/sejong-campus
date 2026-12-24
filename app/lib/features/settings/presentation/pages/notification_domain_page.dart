import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/app_row.dart';
import '../../domain/entities/notification_settings.dart';
import '../providers/notification_settings_provider.dart';
import '../widgets/keyword_editor.dart';
import '../widgets/notification_settings_view.dart';
import 'settings_page.dart';

/// 도메인 하나를 통째로, 또는 그 안의 종류를 하나씩 켜고 끈다.
class NotificationDomainPage extends ConsumerWidget {
  const NotificationDomainPage({super.key, required this.code});

  final String code;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(notificationSettingsProvider.notifier);
    final domain = ref.watch(notificationSettingsProvider).value?.domains.where((it) => it.code == code).firstOrNull;
    return NotificationSettingsView(
      title: domain?.label ?? '알림',
      builder: (settings) => [
        if (domain != null) ...[
          AppSwitchRow(
            label: '${domain.label} 알림 받기',
            value: domain.enabled,
            onChanged: settings.enabled
                ? (enabled) => saveNotificationChange(context, notifier.setDomain(code, enabled))
                : null,
          ),
          const SettingsHeading('받을 알림'),
          for (final kind in domain.kinds) ...[
            AppSwitchRow(
              label: kind.label,
              value: kind.enabled,
              onChanged: settings.enabled && domain.enabled
                  ? (enabled) => saveNotificationChange(context, notifier.setKind(code, kind.code, enabled))
                  : null,
            ),
            if (kind.code == NotificationSettings.keywordCode)
              KeywordEditor(
                keywords: settings.keywords,
                enabled: settings.enabled && domain.enabled && kind.enabled,
                onChanged: (keywords) => saveNotificationChange(context, notifier.setKeywords(keywords)),
              ),
          ],
        ],
      ],
    );
  }
}
