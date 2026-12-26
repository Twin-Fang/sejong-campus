import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_row.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/section_failed.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../../settings/presentation/pages/settings_page.dart';
import '../../../settings/presentation/providers/notification_settings_provider.dart';
import '../../../settings/presentation/widgets/notification_settings_view.dart';
import '../../course_providers.dart';
import '../../domain/entities/course.dart';
import '../course_labels.dart';
import '../providers/course_data_providers.dart';
import '../widgets/course_alarm_sheet.dart';
import '../widgets/course_sections.dart';

// 서버(NotificationKind)의 이름이다
const _dueCodes = {'COURSE_ASSIGNMENT', 'COURSE_VIDEO'};

/// 과목에 보일 정보, 모든 과목과 과목마다의 알림, 집현캠퍼스 연결.
class CourseSettingsPage extends ConsumerStatefulWidget {
  const CourseSettingsPage({super.key});

  @override
  ConsumerState<CourseSettingsPage> createState() => _CourseSettingsPageState();
}

class _CourseSettingsPageState extends ConsumerState<CourseSettingsPage> {
  /// 바꾼 뒤의 값. 바꾸지 않았으면 null이고 받은 값을 쓴다.
  Set<CourseInfo>? _hidden;
  bool _busy = false;

  /// 화면을 먼저 바꾸고, 저장하지 못하면 되돌린다.
  Future<void> _setInfo(Set<CourseInfo> before, CourseInfo info, bool shown) async {
    if (_busy) return;
    final container = ProviderScope.containerOf(context, listen: false);
    setState(() {
      _busy = true;
      _hidden = shown ? before.difference({info}) : {...before, info};
    });
    var saved = before;
    await attempt(context, () async {
      saved = await container.read(courseRepositoryProvider).setInfo(info, shown);
      container
        ..invalidate(myCoursesProvider)
        ..invalidate(courseDetailProvider);
    });
    if (!mounted) return;
    setState(() {
      _busy = false;
      _hidden = saved;
    });
  }

  Future<void> _disconnect() async {
    final confirmed = await showConfirmDialog(
      context,
      title: '연결을 끊을까요?',
      message: '가져온 공지 제목과 마감, 과목 설정을 바로 지우고 과목 알림도 멈춰요. 과목 채팅방은 그대로 남아요.',
      confirmLabel: '연결 끊기',
    );
    if (!confirmed || !mounted) return;
    if (!await attempt(context, ref.read(courseRepositoryProvider).disconnect) || !mounted) return;
    refreshCourses(ref);
    showNotice(context, '연결을 끊었어요');
    context.canPop() ? context.pop() : context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    final connection = currentOf(ref.watch(courseConnectionProvider));
    final coursesAsync = ref.watch(myCoursesProvider);
    final mine = currentOf(coursesAsync);
    final notifier = ref.read(notificationSettingsProvider.notifier);
    return NotificationSettingsView(
      title: '내 과목 설정',
      builder: (settings) {
        final domain = settings.domains.where((it) => it.code == courseDomainCode).firstOrNull;
        final hidden = _hidden ?? mine?.hiddenInfo;
        return [
          if (connection?.connected ?? false) ...[
            const SettingsHeading('과목에 보일 정보', divided: false),
            if (hidden != null)
              for (final info in CourseInfo.values)
                AppSwitchRow(
                  label: info.label,
                  value: !hidden.contains(info),
                  onChanged: (shown) => _setInfo(hidden, info, shown),
                )
            else
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s8),
                child: coursesAsync.hasError && !coursesAsync.isLoading
                    ? SectionFailed(
                        errorMessageOf(coursesAsync.error!),
                        onRetry: () => ref.invalidate(myCoursesProvider),
                      )
                    : const Skeleton(height: 120),
              ),
          ],
          if (domain != null) ...[
            SettingsHeading('알림', divided: connection?.connected ?? false),
            if (settings.enabled)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: AppSpace.s20),
                child: MutedText('모든 과목에 적용해요.'),
              )
            else
              AppRow(
                label: '모든 알림이 꺼져 있어요',
                description: '알림 설정에서 켜면 아래에서 고른 것을 받아요',
                onTap: () => context.push('/settings/notifications'),
              ),
            for (final kind in domain.kinds)
              AppSwitchRow(
                label: kind.label,
                description: _dueCodes.contains(kind.code) ? '3일 전, 하루 전, 당일에 알려 드려요' : null,
                value: domain.enabled && kind.enabled,
                onChanged: (enabled) =>
                    saveNotificationChange(context, notifier.setKind(courseDomainCode, kind.code, enabled)),
              ),
          ],
          if (mine != null && mine.courses.isNotEmpty) ...[
            const SettingsHeading('과목별 알림'),
            for (final course in mine.courses)
              AppRow(
                label: keepWords(course.name),
                description: keepWords(courseAlarmText(settings, course.mutedKinds)),
                onTap: () => showCourseAlarmSheet(context, course),
              ),
          ],
          if (connection != null && connection.connected) ...[
            const SettingsHeading('집현캠퍼스'),
            AppRow(
              label: '연결했어요',
              description: connection.checkedAt == null ? null : checkedText(connection.checkedAt!),
            ),
            AppRow(label: '연결 끊기', onTap: _disconnect),
          ],
        ];
      },
    );
  }
}
