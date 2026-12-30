import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/format.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/section_failed.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../domain/entities/admin.dart';
import '../../domain/entities/admin_permission.dart';
import '../../domain/entities/admin_report.dart';
import '../providers/admin_providers.dart';
import '../widgets/admin_parts.dart';
import '../widgets/maintenance_switch.dart';

const _nextPath = 'M9 6l6 6-6 6';
const _chatPath = 'M5 5h14a1 1 0 0 1 1 1v10a1 1 0 0 1-1 1h-8l-5 3v-3H5a1 1 0 0 1-1-1V6a1 1 0 0 1 1-1Z';
const _talkPath =
    'M5 5h14a1 1 0 0 1 1 1v10a1 1 0 0 1-1 1h-8l-5 3v-3H5a1 1 0 0 1-1-1V6a1 1 0 0 1 1-1ZM8.5 11v.1M12 11v.1M15.5 11v.1';
const _flagPath = 'M6 20V5M6 5h12l-2.5 4L18 13H6';
const _clubPath =
    'M12 8a2.6 2.6 0 1 0 0 5.2a2.6 2.6 0 1 0 0-5.2M7 20.5a5 5 0 0 1 10 0M5 4.5a1.7 1.7 0 1 0 0 3.4M19 4.5a1.7 1.7 0 1 1 0 3.4';
const _gridPath = 'M5 4.5h5v6H5zM14 4.5h5v4h-5zM14 12.5h5v7h-5zM5 14.5h5v5H5z';
const _pinPath = 'M9 4.5h6M10 4.5v6L8 14h8l-2-3.5v-6M12 14v5.5';
const _phonePath =
    'M8 3.500h8a1.500 1.500 0 0 1 1.500 1.500v14a1.500 1.500 0 0 1-1.500 1.500H8A1.500 1.500 0 0 1 6.500 19V5A1.500 1.500 0 0 1 8 3.500ZM11 17.500h2';
const _hornPath = 'M5 10v4h3l8 4V6l-8 4ZM19 10v4';
const _barsPath = 'M5 19v-6M12 19V5M19 19v-9';
const _personPath = 'M12 4.5a3.75 3.75 0 1 0 0 7.500a3.75 3.75 0 1 0 0-7.500M5 20a7 7 0 0 1 14 0';
const _keyPath = 'M8 10.5a3.5 3.5 0 1 0 0 7a3.5 3.5 0 1 0 0-7M10.5 11.5l7-7M15 7l2.5 2.5';

const _appSettings = {AdminPermission.appMaintenance, AdminPermission.appVersion, AdminPermission.dailyAnswers};

/// 관리의 첫 화면. 처리할 일의 건수와 급한 설정을 한눈에 본다. 맡은 일만 보이고, 비는 묶음은 이름도 보이지 않는다.
class AdminHomePage extends ConsumerWidget {
  const AdminHomePage({super.key});

  Future<void> _refresh(ProviderContainer container) async {
    container.invalidate(adminMeProvider);
    refreshAdminWork(container);
    refreshAdminSettings(container);
    refreshAdminPopups(container);
    container.invalidate(adminMemberCountsProvider);
    await container.read(adminPendingProvider.future).then((_) {}, onError: (_) {});
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AdminLoader(
      title: '관리',
      value: ref.watch(adminMeProvider),
      onRetry: () => ref.invalidate(adminMeProvider),
      builder: (me) => _page(context, ref, me),
    );
  }

  Widget _page(BuildContext context, WidgetRef ref, AdminMe me) {
    final container = ProviderScope.containerOf(context);
    final groups = [_work(context, ref, me), _members(context, ref, me), _settings(context, ref, me)];
    final shown = groups.where((group) => group.isNotEmpty).toList();
    return AdminScaffold(
      title: '관리',
      onRefresh: () => _refresh(container),
      children: [
        if (me.can(AdminPermission.appMaintenance))
          if (ref.watch(adminSettingsProvider).value case final settings? when settings.isMaintaining)
            MaintenanceBox(settings: settings),
        for (final (index, group) in shown.indexed) ...[
          if (index > 0) ...[const SizedBox(height: AppSpace.s12), const SectionGap()],
          ...group,
        ],
        if (shown.isEmpty) const AdminNote('지금은 확인할 일이 없어요.'),
        if (me.isOwner) const AdminNote('결제와 나머지 설정은 웹 관리자 페이지에서 바꿀 수 있어요.'),
      ],
    );
  }

  List<Widget> _work(BuildContext context, WidgetRef ref, AdminMe me) {
    final canReport = me.canAny(ReportKind.values.map((kind) => kind.permission));
    final rows = [
      if (me.can(AdminPermission.inquiry)) (_chatPath, '문의', (AdminPending it) => it.inquiries, '/admin/inquiries'),
      if (me.can(AdminPermission.support)) (_talkPath, '학생 메시지', (AdminPending it) => it.replies, '/admin/support'),
      if (canReport) (_flagPath, '신고', (AdminPending it) => it.reports, '/admin/reports'),
      if (me.can(AdminPermission.club)) (_clubPath, '동아리 신청', (AdminPending it) => it.clubs, '/admin/clubs'),
      if (me.can(AdminPermission.showcase))
        (_gridPath, '세종 앱 모음 신청', (AdminPending it) => it.showcases, '/admin/showcases'),
      if (me.can(AdminPermission.studentNews))
        (_pinPath, '학생 소식 신청', (AdminPending it) => it.studentNews, '/admin/student-news'),
    ];
    if (rows.isEmpty) return const [];
    final async = ref.watch(adminPendingProvider), pending = async.value;
    return [
      const AdminHeading('처리할 일'),
      if (pending == null)
        ..._waiting(async, '처리할 일을', () => ref.invalidate(adminPendingProvider))
      else
        for (final (icon, label, countOf, path) in rows)
          _Row(
            icon: icon,
            label: label,
            count: countOf(pending),
            value: countOf(pending) == 0 ? '모두 봤어요' : null,
            onTap: () => context.push(path),
          ),
    ];
  }

  List<Widget> _members(BuildContext context, WidgetRef ref, AdminMe me) {
    if (!me.can(AdminPermission.memberView)) return const [];
    return [
      const AdminHeading('학생'),
      _Row(
        icon: _personPath,
        label: '학생 관리',
        value: switch (ref.watch(adminMemberCountsProvider)) {
          AsyncValue(value: final counts?) => '${commaText(counts.total)}명',
          AsyncValue(hasError: true, isLoading: false) => '불러오지 못했어요',
          _ => null,
        },
        onTap: () => context.push('/admin/members'),
      ),
    ];
  }

  String? _popupText(WidgetRef ref) {
    final shown = ref.watch(adminPopupsProvider).value?.where((popup) => popup.isShown).length;
    return shown == null ? null : (shown == 0 ? '없어요' : '$shown개 보이고 있어요');
  }

  List<Widget> _settings(BuildContext context, WidgetRef ref, AdminMe me) {
    final needsSettings = me.canAny(_appSettings);
    final rows = [
      if (needsSettings) ..._appRows(context, ref, me),
      if (me.can(AdminPermission.popupNotice))
        _Row(icon: _hornPath, label: '팝업 공지', value: _popupText(ref), onTap: () => context.push('/admin/popups')),
      if (me.can(AdminPermission.loginUnlock))
        _Row(icon: _keyPath, label: '로그인 제한 풀기', onTap: () => context.push('/admin/login-unlock')),
    ];
    return rows.isEmpty ? const [] : [const AdminHeading('급한 설정'), ...rows];
  }

  List<Widget> _appRows(BuildContext context, WidgetRef ref, AdminMe me) {
    final async = ref.watch(adminSettingsProvider), settings = async.value;
    if (settings == null) return _waiting(async, '설정을', () => ref.invalidate(adminSettingsProvider));
    final [ios, android] = [for (final platform in AppPlatform.values) settings[platform.versionKey]];
    return [
      if (me.can(AdminPermission.appMaintenance))
        _Row(
          icon: stopPath,
          label: '앱 점검',
          value: settings.isMaintaining ? '점검 중' : '꺼짐',
          isAlarm: settings.isMaintaining,
          onTap: () => context.push('/admin/maintenance'),
        ),
      if (me.can(AdminPermission.appVersion))
        _Row(
          icon: _phonePath,
          label: '앱 최소 버전',
          value: ios == android ? ios : 'iPhone $ios\nAndroid $android',
          onTap: () => context.push('/admin/versions'),
        ),
      if (me.can(AdminPermission.dailyAnswers))
        _Row(
          icon: _barsPath,
          label: 'AI 하루 답변 수',
          value: '${commaText(int.parse(settings[AdminKey.dailyAnswers]))}번',
          onTap: () => context.push('/admin/answers'),
        ),
    ];
  }

  List<Widget> _waiting(AsyncValue<Object?> async, String what, VoidCallback onRetry) => [
    Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
      child: async.hasError && !async.isLoading
          ? SectionFailed('$what 불러오지 못했어요. ${errorMessageOf(async.error!)}', onRetry: onRetry)
          : const Column(
              children: [
                SkeletonRow(lines: [.5]),
                SkeletonRow(lines: [.4]),
                SkeletonRow(lines: [.6]),
              ],
            ),
    ),
  ];
}

class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.label,
    required this.onTap,
    this.value,
    this.count = 0,
    this.isAlarm = false,
  });

  final String icon;
  final String label;
  final String? value;
  final int count;
  final bool isAlarm;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s8),
              child: Row(
                spacing: AppSpace.s12,
                children: [
                  LineIcon(icon),
                  Expanded(child: Text(keepWords(label), style: textTheme.bodyLarge)),
                  if (value case final value?)
                    Expanded(
                      child: Text(
                        value,
                        textAlign: TextAlign.end,
                        style: textTheme.bodyMedium?.copyWith(
                          color: isAlarm ? colors.fgBrand : null,
                          fontWeight: isAlarm ? AppFont.bold : null,
                        ),
                      ),
                    ),
                  if (count > 0)
                    Container(
                      constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
                      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s6, vertical: AppSpace.s2),
                      alignment: Alignment.center,
                      decoration: ShapeDecoration(color: colors.fgBrand, shape: const StadiumBorder()),
                      child: Text(
                        '$count',
                        semanticsLabel: '$count건',
                        style: textTheme.labelSmall?.copyWith(color: AppColors.onSolid, fontWeight: AppFont.bold),
                      ),
                    ),
                  LineIcon(_nextPath, size: AppSpace.s20, color: colors.fgSubtle),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 점검 중임을 알리고 바로 끈다.
class MaintenanceBox extends StatelessWidget {
  const MaintenanceBox({super.key, required this.settings});

  final AdminSettings settings;

  @override
  Widget build(BuildContext context) {
    final end = settings.maintenanceEnd;
    return StatusBox(
      label: '점검 중이에요',
      title: '모든 학생이 앱을 쓸 수 없어요',
      note: end == null ? '끝나는 때를 정하지 않았어요' : '${longTime(end)}에 끝날 예정이에요',
      isAlarm: true,
      action: MaintenanceOffButton(
        builder: (onPressed) => AppButton(label: '점검 끄기', onPressed: onPressed),
      ),
    );
  }
}
