import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_row.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../settings/presentation/providers/notification_settings_provider.dart';
import '../../course_providers.dart';
import '../../domain/entities/course.dart';
import '../course_labels.dart';
import '../providers/course_data_providers.dart';

/// 과목 하나의 알림을 고르는 창. [linked]면 모든 과목에서 끈 알림이 있을 때 설정으로 가는 버튼을 두고, 누르면 true다.
/// 알림 설정을 받은 뒤에 연다.
Future<bool> showCourseAlarmSheet(BuildContext context, Course course, {bool linked = false}) async =>
    await showAppBottomSheet<bool>(context, builder: (_) => _CourseAlarmSheet(course, linked: linked)) ?? false;

class _CourseAlarmSheet extends ConsumerStatefulWidget {
  const _CourseAlarmSheet(this.course, {required this.linked});

  final Course course;
  final bool linked;

  @override
  ConsumerState<_CourseAlarmSheet> createState() => _CourseAlarmSheetState();
}

class _CourseAlarmSheetState extends ConsumerState<_CourseAlarmSheet> {
  late Set<String> _muted = widget.course.mutedKinds;
  bool _busy = false;

  /// 화면을 먼저 바꾸고, 저장하지 못하면 되돌린다.
  Future<void> _change(Iterable<String> codes, bool on) async {
    if (_busy) return;
    final before = _muted;
    final container = ProviderScope.containerOf(context, listen: false);
    setState(() {
      _busy = true;
      _muted = on ? before.difference({...codes}) : {...before, ...codes};
    });
    var saved = before;
    await attempt(context, () async {
      saved = await container.read(courseRepositoryProvider).setNotifications(widget.course.id, codes, on);
      container
        ..invalidate(myCoursesProvider)
        ..invalidate(courseDetailProvider(widget.course.id));
    });
    if (!mounted) return;
    setState(() {
      _busy = false;
      _muted = saved;
    });
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(notificationSettingsProvider).value;
    if (settings == null) return const SizedBox.shrink();
    final textTheme = Theme.of(context).textTheme;
    final kinds = courseAlarmKinds(settings, _muted);
    final hasBlocked = kinds.any((kind) => !kind.allowed);
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s8,
        children: [
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    child: Text('과목 알림', style: textTheme.titleLarge?.copyWith(fontSize: AppFont.s21)),
                  ),
                  Text(keepWords(widget.course.name), style: textTheme.bodyMedium?.copyWith(fontSize: AppFont.s16)),
                  for (final note in [
                    if (!settings.enabled) '모든 알림이 꺼져 있어요. 알림 설정에서 켜면 아래에서 고른 것을 받아요.',
                    if (hasBlocked) '모든 과목에서 끈 알림은 내 과목 설정의 알림에서 켤 수 있어요.',
                  ])
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpace.s8),
                      child: Text(keepWords(note), style: textTheme.bodyMedium),
                    ),
                  const SizedBox(height: AppSpace.s8),
                  AppSwitchRow(
                    label: '이 과목 알림 받기',
                    value: kinds.any((kind) => kind.on),
                    padding: EdgeInsets.zero,
                    onChanged: kinds.any((kind) => kind.allowed)
                        ? (on) => _change(kinds.map((kind) => kind.code), on)
                        : null,
                  ),
                  const Divider(),
                  for (final kind in kinds)
                    AppSwitchRow(
                      label: kind.label,
                      description: kind.allowed ? null : '모든 과목에서 꺼 뒀어요',
                      value: kind.on,
                      padding: EdgeInsets.zero,
                      onChanged: kind.allowed ? (on) => _change([kind.code], on) : null,
                    ),
                ],
              ),
            ),
          ),
          if (widget.linked && hasBlocked) AppButton(label: '설정에서 켜기', onPressed: () => Navigator.pop(context, true)),
          AppButton(label: '닫기', neutral: true, onPressed: () => Navigator.pop(context)),
        ],
      ),
    );
  }
}
