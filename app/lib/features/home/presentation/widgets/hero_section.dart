import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/network/dio_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../notice/domain/entities/notice_category.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../../notice/presentation/widgets/category_icon.dart';
import '../../domain/entities/home_data.dart';
import '../providers/home_data_providers.dart';

const _clockPath = 'M12 4a8 8 0 1 0 0 16 8 8 0 0 0 0-16zM12 8v4.3l2.8 1.7';
const _nextPath = 'M9 6l6 6-6 6';

/// 홈의 첫 구역. 오늘 마감만 색 띠로 보이고 나머지는 한 줄씩이다.
class HeroSection extends ConsumerWidget {
  const HeroSection({super.key, required this.onClosing, required this.onOutside});

  /// 아래의 오늘 마감과 학교 밖 구역으로 내려간다.
  final VoidCallback onClosing;
  final VoidCallback onOutside;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loggedIn = ref.watch(sessionTokenProvider) != null;
    final student = loggedIn ? ref.watch(meProvider) : null;
    final me = student == null || student.isReloading ? null : student.value;
    final closing = ref.watch(closingTodayProvider);
    final urgent = ref.watch(urgentProvider);
    final eligible = me == null ? 0 : (ref.watch(activityProvider).value?.eligibleNow ?? 0);
    final found = me == null
        ? 0
        : PickKind.values.fold(0, (n, kind) => n + (ref.watch(picksProvider(kind)).value?.length ?? 0));
    final waiting = (closing.isLoading && !closing.hasValue) || urgent.isLoading;
    final rows = closing.value ?? const <ClosingNotice>[];
    final title = me == null
        ? '지금 캠퍼스에서\n무슨 일이 있나요?'
        : '${me.name} 님,\n${waiting || closing.hasError || rows.isNotEmpty || eligible + found > 0 ? '오늘 챙길 일이에요' : '오늘은 마감이 없어요'}';
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.s24, bottom: AppSpace.s20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
            child: student != null && student.isLoading && !student.hasValue
                ? const Skeleton(height: 70)
                : Text(keepWords(title), style: Theme.of(context).textTheme.headlineMedium),
          ),
          const SizedBox(height: AppSpace.s16),
          if (waiting)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: AppSpace.s20),
              child: Skeleton(height: 100),
            )
          else if (rows.isNotEmpty)
            _ClosingBand(rows: rows, urgent: urgent.value, onClosing: onClosing),
          if (eligible > 0)
            _CountRow(
              iconPath: NoticeCategory.education.iconPath,
              label: '지원할 수 있는 공지',
              count: eligible,
              onTap: () => context.go('/me'),
            ),
          // 학교 밖 구역은 한참 아래라 첫 화면에서 바로 가게 한다
          if (found > 0)
            _CountRow(
              iconPath: NoticeCategory.contest.iconPath,
              label: '학교 밖 공모전·대외활동',
              count: found,
              onTap: onOutside,
            ),
        ],
      ),
    );
  }
}

/// 오늘 마감 띠. 나와 상관있는 공지가 있으면 그 한 건을, 없으면 건수만 크게 보인다.
class _ClosingBand extends StatelessWidget {
  const _ClosingBand({required this.rows, required this.urgent, required this.onClosing});

  final List<ClosingNotice> rows;
  final UrgentNotice? urgent;
  final VoidCallback onClosing;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final urgent = this.urgent;
    final first = rows.map((r) => r.notice.applyEndTime).nonNulls.where((time) => closesIn(time).isNotEmpty).toList()
      ..sort();
    final (strong, detail) = urgent == null
        ? ('공지 ${rows.length}건이 오늘 닫혀요', first.isEmpty ? '' : '가장 빠른 건 ${first.first}까지예요')
        : (
            urgent.notice.title,
            [closesIn(urgent.notice.applyEndTime), urgent.why].where((s) => s.isNotEmpty).join(' · '),
          );
    return Material(
      color: colors.bgBrandWeak,
      child: InkWell(
        onTap: urgent == null ? onClosing : () => context.push('/notices/${urgent.notice.id}'),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpace.s4,
            children: [
              Row(
                spacing: AppSpace.s6,
                children: [
                  LineIcon(_clockPath, size: AppSpace.s20, color: colors.fgBrand),
                  Expanded(
                    child: Text(
                      urgent == null ? '오늘 마감' : '오늘 마감 ${rows.length}건',
                      style: textTheme.bodyMedium?.copyWith(color: colors.fgBrand, fontWeight: AppFont.bold),
                    ),
                  ),
                  LineIcon(_nextPath, size: AppSpace.s20, color: colors.fgBrand),
                ],
              ),
              Text(keepWords(strong), style: textTheme.titleLarge),
              if (detail.isNotEmpty) Text(keepWords(detail), style: textTheme.bodyMedium),
            ],
          ),
        ),
      ),
    );
  }
}

class _CountRow extends StatelessWidget {
  const _CountRow({required this.iconPath, required this.label, required this.count, required this.onTap});

  final String iconPath;
  final String label;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s14),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: colors.strokeWeak)),
        ),
        child: Row(
          spacing: AppSpace.s12,
          children: [
            LineIcon(iconPath),
            Expanded(child: Text(keepWords(label), style: textTheme.bodyLarge)),
            Text('$count건', style: textTheme.bodyLarge?.copyWith(fontWeight: AppFont.bold)),
            LineIcon(_nextPath, size: AppSpace.s20, color: colors.fgSubtle),
          ],
        ),
      ),
    );
  }
}
