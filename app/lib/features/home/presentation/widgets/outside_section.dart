import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/links/open_link.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../notice/notice_providers.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../../notice/presentation/widgets/loadable.dart';
import '../../../saves/presentation/widgets/save_button.dart';
import '../../domain/entities/home_data.dart';
import '../providers/home_data_providers.dart';
import '../providers/retry_student.dart';
import 'home_section.dart';

/// 학교 밖 공모전이나 대외활동 한 구역: 첫 건은 크게, 나머지는 목록.
class OutsideSection extends ConsumerStatefulWidget {
  const OutsideSection({super.key, required this.kind});

  final PickKind kind;

  @override
  ConsumerState<OutsideSection> createState() => _OutsideSectionState();
}

class _OutsideSectionState extends ConsumerState<OutsideSection> {
  bool _more = false;

  @override
  Widget build(BuildContext context) {
    final kind = widget.kind;
    final provider = picksProvider(kind);
    return HomeSection(
      title: kind.title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s16,
        children: [
          SectionNote(kind.sub),
          Loadable(
            value: ref.watch(provider),
            errorText: kind.failed,
            onRetry: () => retryStudent(ref, provider),
            loading: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.s12,
              children: [SectionNote(kind.wait), const Skeleton(height: 72), const Skeleton(height: 48)],
            ),
            builder: (rows) {
              if (rows.isEmpty) return SectionNote(kind.empty);
              final rest = rows.skip(1).toList();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Pick(pick: rows.first, first: true),
                  for (final pick in _more ? rest : rest.take(2)) ...[const Divider(), _Pick(pick: pick)],
                  if (!_more && rest.length > 2)
                    AppButton(
                      label: '${rest.length - 2}개 더 보기',
                      neutral: true,
                      onPressed: () => setState(() => _more = true),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _Pick extends ConsumerWidget {
  const _Pick({required this.pick, this.first = false});

  final ContestPick pick;
  final bool first;

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    final opened = await openWebLink(pick.notice.url);
    if (!context.mounted) return;
    if (!opened) {
      showErrorNotice(context, '원문을 열지 못했어요. 잠시 뒤 다시 시도해 주세요.');
      return;
    }
    await ref.read(noticeRepositoryProvider).recordView(pick.notice.id);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final notice = pick.notice;
    final end = notice.applyEnd;
    final left = end == null ? null : daysLeft(end);
    // 지원 자격은 판정하지 않으므로 크림슨은 마감이 가까울 때만 쓴다
    final soon = left != null && left >= 0 && left <= 3;
    final meta = [
      notice.source,
      if (notice.organization != notice.source) notice.organization,
      periodLabel(null, end),
    ].where((s) => s.isNotEmpty).join(' · ');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpace.s4,
        children: [
          Text(
            left != null && left > 0 ? '마감이 $left일 남았어요' : leftLabel(end),
            style: (first ? textTheme.titleLarge : textTheme.bodyMedium)?.copyWith(
              fontWeight: AppFont.bold,
              color: soon ? context.colors.fgBrand : null,
            ),
          ),
          Text(keepWords(notice.title), style: first ? textTheme.titleLarge : textTheme.bodyLarge),
          Text(pick.why, style: textTheme.bodyMedium),
          Text(meta, style: textTheme.labelSmall?.copyWith(color: context.colors.fgSubtle)),
          // 큰 글자에서는 두 줄이 된다
          OverflowBar(
            alignment: MainAxisAlignment.spaceBetween,
            children: [
              AppLinkButton(label: '원문 보기 ↗', onPressed: () => _open(context, ref)),
              SaveButton(notice: notice),
            ],
          ),
        ],
      ),
    );
  }
}
