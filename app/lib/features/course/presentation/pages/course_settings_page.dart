import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_row.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../../settings/presentation/pages/settings_page.dart';
import '../../../settings/presentation/providers/notification_settings_provider.dart';
import '../../../settings/presentation/widgets/notification_settings_view.dart';
import '../../course_providers.dart';
import '../course_labels.dart';
import '../providers/course_data_providers.dart';
import '../widgets/course_sections.dart';

// 서버(NotificationDomain, NotificationKind)의 이름이다
const _domainCode = 'COURSE';
const _dueCodes = {'COURSE_ASSIGNMENT', 'COURSE_VIDEO'};

/// 내 과목의 알림과 집현캠퍼스 연결.
class CourseSettingsPage extends ConsumerWidget {
  const CourseSettingsPage({super.key});

  Future<void> _disconnect(BuildContext context, WidgetRef ref) async {
    final confirmed = await showConfirmDialog(
      context,
      title: '연결을 끊을까요?',
      message: '가져온 공지 제목과 마감을 바로 지우고 과목 알림도 멈춰요. 과목 채팅방은 그대로 남아요.',
      confirmLabel: '연결 끊기',
    );
    if (!confirmed || !context.mounted) return;
    if (!await attempt(context, ref.read(courseRepositoryProvider).disconnect) || !context.mounted) return;
    refreshCourses(ref);
    showNotice(context, '연결을 끊었어요');
    context.canPop() ? context.pop() : context.go('/');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final connection = currentOf(ref.watch(courseConnectionProvider));
    final notifier = ref.read(notificationSettingsProvider.notifier);
    return NotificationSettingsView(
      title: '내 과목 설정',
      builder: (settings) {
        final domain = settings.domains.where((it) => it.code == _domainCode).firstOrNull;
        return [
          if (domain != null) ...[
            const SettingsHeading('알림', divided: false),
            // 전체나 묶음이 꺼져 있으면 아래에서 켜도 오지 않으므로 켜는 곳으로 보낸다
            if (!settings.enabled || !domain.enabled)
              AppRow(
                label: '과목 알림이 꺼져 있어요',
                description: '알림 설정에서 켜면 골라 받을 수 있어요',
                onTap: () => context.push('/settings/notifications${settings.enabled ? '/$_domainCode' : ''}'),
              )
            else
              for (final kind in domain.kinds)
                AppSwitchRow(
                  label: kind.label,
                  description: _dueCodes.contains(kind.code) ? '3일 전, 하루 전, 당일에 알려 드려요' : null,
                  value: kind.enabled,
                  onChanged: (enabled) =>
                      saveNotificationChange(context, notifier.setKind(_domainCode, kind.code, enabled)),
                ),
            const SizedBox(height: AppSpace.s16),
          ],
          if (connection != null && connection.connected) ...[
            const SettingsHeading('집현캠퍼스'),
            AppRow(
              label: '연결했어요',
              description: connection.checkedAt == null ? null : checkedText(connection.checkedAt!),
            ),
            AppRow(label: '연결 끊기', onTap: () => _disconnect(context, ref)),
          ],
        ];
      },
    );
  }
}
