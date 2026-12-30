import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/app_line_tabs.dart';
import '../../../../core/widgets/section_failed.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../domain/entities/admin_permission.dart';
import '../../domain/entities/admin_report.dart';
import '../providers/admin_providers.dart';
import '../widgets/admin_paged.dart';
import '../widgets/admin_parts.dart';
import 'admin_report_page.dart';

/// 신고 여덟 가지 가운데 볼 수 있는 것의 목록. 모두 섞어 보거나 한 종류만 골라 이어서 본다.
class AdminReportsPage extends ConsumerStatefulWidget {
  const AdminReportsPage({super.key});

  @override
  ConsumerState<AdminReportsPage> createState() => _AdminReportsPageState();
}

class _AdminReportsPageState extends ConsumerState<AdminReportsPage> {
  bool _isHandled = false;
  ReportKind? _picked;
  int _pages = 1;

  ReportsKey _key(ReportKind kind, [int page = 0]) => (kind: kind, isHandled: _isHandled, page: page);

  /// 볼 수 있는 신고의 종류. AdminGuard가 이미 받아 둔 값이다.
  List<ReportKind> _kinds(AdminMe? me) => [
    for (final kind in ReportKind.values)
      if (me?.can(kind.permission) ?? false) kind,
  ];

  Future<void> _refresh() async {
    final kinds = _kinds(ref.read(adminMeProvider).value);
    ref.invalidate(adminReportsProvider);
    await Future.wait([
      for (final kind in kinds) ref.read(adminReportsProvider(_key(kind)).future).then((_) {}, onError: (_) {}),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final kinds = _kinds(ref.watch(adminMeProvider).value);
    final firsts = {for (final kind in kinds) kind: ref.watch(adminReportsProvider(_key(kind)))};
    final shown = [
      for (final MapEntry(key: kind, value: page) in firsts.entries)
        if (page.value?.items.isNotEmpty ?? false) kind,
    ];
    // 마지막 신고를 처리해 종류가 사라지면 모두로 돌아간다
    final picked = shown.contains(_picked) ? _picked : null;
    return AdminScaffold(
      title: '신고',
      onRefresh: _refresh,
      children: [
        AppLineTabs(
          options: const [(false, '처리 전'), (true, '처리함')],
          selected: _isHandled,
          onSelect: (isHandled) => setState(() {
            _isHandled = isHandled;
            _picked = null;
            _pages = 1;
          }),
        ),
        if (shown.isNotEmpty)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s14, AppSpace.s20, AppSpace.s4),
            child: Row(
              spacing: AppSpace.s8,
              children: [
                for (final kind in [null, ...shown])
                  AppChip(
                    label: kind?.label ?? '모두',
                    selected: kind == picked,
                    onTap: () => setState(() {
                      _picked = kind;
                      _pages = 1;
                    }),
                  ),
              ],
            ),
          ),
        if (picked == null)
          ..._all(firsts)
        else
          ...pagedRows(
            pages: [for (var page = 0; page < _pages; page++) ref.watch(adminReportsProvider(_key(picked, page)))],
            empty: '',
            row: _row,
            onMore: () => setState(() => _pages++),
            onRetry: () => ref.invalidate(adminReportsProvider(_key(picked, _pages - 1))),
          ),
      ],
    );
  }

  // 한 종류를 받지 못해도 나머지는 보인다
  List<Widget> _all(Map<ReportKind, AsyncValue<Object?>> firsts) {
    final pages = {for (final kind in firsts.keys) kind: ref.watch(adminReportsProvider(_key(kind)))};
    final reports = [for (final page in pages.values) ...?page.value?.items]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final isLoading = pages.values.any((page) => page.isLoading && page.value == null);
    return [
      for (final MapEntry(key: kind, value: page) in pages.entries)
        if (page.hasError && !page.isLoading && page.value == null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s8),
            child: SectionFailed(
              '${kind.label} 신고를 불러오지 못했어요. ${errorMessageOf(page.error!)}',
              onRetry: () => ref.invalidate(adminReportsProvider(_key(kind))),
            ),
          ),
      for (final report in reports) ...[_row(report), const Divider()],
      if (isLoading)
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSpace.s20),
          child: Column(children: [SkeletonRow(), SkeletonRow(), SkeletonRow()]),
        )
      else if (reports.isEmpty && pages.values.every((page) => page.hasValue))
        AdminNote(_isHandled ? '처리한 신고가 여기에 모여요' : '확인할 신고를 모두 봤어요'),
      if (pages.values.any((page) => page.value?.hasMore ?? false)) const AdminNote('종류를 고르면 더 볼 수 있어요.'),
    ];
  }

  Widget _row(AdminReport report) => AdminItem(
    title: report.headline,
    about: [
      report.isQuizRoom ? report.place : report.kind.label,
      if (report.reasons.isNotEmpty)
        '${report.reasons.first.label}${report.reasons.length > 1 ? ' 외 ${report.reasons.length - 1}건' : ''}',
    ].join(' · '),
    tail: report.isHandled ? report.outcome : pastText(report.createdAt),
    onTap: () => context.push('/admin/report', extra: report),
  );
}
