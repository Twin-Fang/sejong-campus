import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/push/push_device.dart';
import '../../../../core/widgets/app_row.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../domain/entities/notification_settings.dart';
import '../providers/notification_settings_provider.dart';
import '../widgets/notification_settings_view.dart';
import 'settings_page.dart';

/// 전체 알림과 소리 없이 받는 시간. 도메인을 누르면 그 안의 종류를 켜고 끈다.
class NotificationSettingsPage extends ConsumerWidget {
  const NotificationSettingsPage({super.key});

  Future<void> _allow(BuildContext context, WidgetRef ref) async {
    final allowed = await ref.read(pushDeviceProvider).askPermission();
    if (!context.mounted) return;
    ref.invalidate(pushAllowedProvider);
    if (!allowed) showErrorNotice(context, '휴대폰 설정에서 세종캠퍼스 알림을 켜 주세요.');
  }

  Future<void> _pickTime(BuildContext context, ClockTime current, Future<void> Function(ClockTime time) save) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current.hour, minute: current.minute),
      cancelText: '닫기',
      confirmText: '고르기',
    );
    if (picked == null || !context.mounted) return;
    await saveNotificationChange(context, save((hour: picked.hour, minute: picked.minute)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(notificationSettingsProvider.notifier);
    return NotificationSettingsView(
      title: '알림',
      builder: (settings) {
        final NotificationSettings(:enabled, :quiet, :domains) = settings;
        return [
          if (ref.watch(pushAllowedProvider).value == false)
            AppRow(label: '휴대폰 알림이 꺼져 있어요', value: '켜기', onTap: () => _allow(context, ref)),
          AppSwitchRow(
            label: '전체 알림',
            value: enabled,
            onChanged: (value) => saveNotificationChange(context, notifier.setEnabled(value)),
          ),
          if (enabled) ...[
            const SettingsHeading('소리 없이 받는 시간'),
            AppSwitchRow(
              label: '정한 시간에는 소리 없이 받기',
              description: '알림은 그대로 오고 소리와 진동만 꺼요',
              value: quiet.enabled,
              onChanged: (value) => saveNotificationChange(
                context,
                notifier.setQuiet((enabled: value, start: quiet.start, end: quiet.end)),
              ),
            ),
            if (quiet.enabled) ...[
              AppRow(
                label: '시작',
                value: _timeLabel(quiet.start),
                onTap: () => _pickTime(
                  context,
                  quiet.start,
                  (time) => notifier.setQuiet((enabled: true, start: time, end: quiet.end)),
                ),
              ),
              AppRow(
                label: '끝',
                value: _timeLabel(quiet.end),
                onTap: () => _pickTime(
                  context,
                  quiet.end,
                  (time) => notifier.setQuiet((enabled: true, start: quiet.start, end: time)),
                ),
              ),
            ],
            const SettingsHeading('받을 알림'),
            for (final domain in domains)
              AppRow(
                label: domain.label,
                value: _summary(domain),
                onTap: () => context.push('/settings/notifications/${domain.code}'),
              ),
          ],
        ];
      },
    );
  }
}

/// "모두 받아요", "5개 중 3개", "꺼 뒀어요".
String _summary(NotificationDomain domain) {
  final on = domain.kinds.where((kind) => kind.enabled).length;
  if (!domain.enabled || on == 0) return '꺼 뒀어요';
  return on == domain.kinds.length ? '모두 받아요' : '${domain.kinds.length}개 중 $on개';
}

/// "오후 10:00".
String _timeLabel(ClockTime time) {
  final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
  return '${time.hour < 12 ? '오전' : '오후'} $hour:${'${time.minute}'.padLeft(2, '0')}';
}
