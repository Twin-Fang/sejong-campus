import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../gather/presentation/gather_labels.dart' show contestGatherPath;
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../../notice/presentation/widgets/loadable.dart';
import '../../../saves/presentation/widgets/save_button.dart';
import '../../domain/entities/home_data.dart';
import '../providers/home_data_providers.dart';
import '../providers/retry_student.dart';
import 'home_section.dart';
import 'topic_lists.dart';

/// 학교 밖 공모전이나 대외활동: 첫 건은 크게, 나머지는 목록.
class OutsideList extends ConsumerStatefulWidget {
  const OutsideList({super.key, required this.kind});

  final PickKind kind;

  @override
  ConsumerState<OutsideList> createState() => _OutsideListState();
}

class _OutsideListState extends ConsumerState<OutsideList> {
  bool _more = false;

  @override
  Widget build(BuildContext context) {
    final kind = widget.kind;
    final provider = picksProvider(kind);
    return Column(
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
            if (rows.isEmpty) return EmptyTopic(kind.empty);
            final rest = rows.skip(1).toList();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Pick(pick: rows.first, first: true, isContest: kind == PickKind.contest),
                for (final pick in _more ? rest : rest.take(2)) ...[
                  const Divider(),
                  _Pick(pick: pick, isContest: kind == PickKind.contest),
                ],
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
    );
  }
}

class _Pick extends StatelessWidget {
  const _Pick({required this.pick, required this.isContest, this.first = false});

  final ContestPick pick;

  /// 공모전이면 제목과 마감을 채운 모집 글로 이어진다.
  final bool isContest;
  final bool first;

  @override
  Widget build(BuildContext context) {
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
              AppLinkButton(label: '자세히 보기', arrow: true, onPressed: () => context.push('/notices/${notice.id}')),
              if (isContest && left != null && left >= 0)
                AppLinkButton(
                  label: '같이 나갈 사람 찾기',
                  arrow: true,
                  onPressed: () => context.push(contestGatherPath(notice.title, end)),
                ),
              SaveButton(notice: notice),
            ],
          ),
        ],
      ),
    );
  }
}
