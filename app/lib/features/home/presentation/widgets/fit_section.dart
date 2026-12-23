import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../notice/domain/entities/notice_detail.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../../notice/presentation/verdict_line.dart';
import '../../../notice/presentation/widgets/loadable.dart';
import '../../../saves/presentation/widgets/save_button.dart';
import '../../domain/entities/home_data.dart';
import '../providers/home_data_providers.dart';
import '../providers/retry_student.dart';
import 'home_section.dart';
import 'interest_guide.dart';

const _first = 3;

/// 나에게 맞는 공지. 3건을 먼저 보이고 나머지는 펼친다. 가장 맞는 첫 공지는 조건을 미리 보인다.
class FitSection extends ConsumerStatefulWidget {
  const FitSection({super.key});

  @override
  ConsumerState<FitSection> createState() => _FitSectionState();
}

class _FitSectionState extends ConsumerState<FitSection> {
  Verdict? _only;
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    return HomeSection(
      title: '나에게 맞는 공지',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const InterestGuide(),
          Loadable(
            value: ref.watch(recommendationsProvider),
            onRetry: () => retryStudent(ref, recommendationsProvider),
            builder: _rows,
          ),
        ],
      ),
    );
  }

  Widget _rows(List<Recommendation> rows) {
    if (rows.isEmpty) return const SectionNote('관심 분야에 맞는 새 공지가 올라오면 여기에 보여요.');
    final tabs = [
      (null, '모두 ${rows.length}'),
      for (final verdict in [Verdict.eligible, Verdict.check])
        (verdict, '${verdict.label} ${rows.where((r) => r.verdict == verdict).length}'),
    ];
    final picked = rows.indexed.where((r) => _only == null || r.$2.verdict == _only).toList();
    final textTheme = Theme.of(context).textTheme;
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AppSpace.s16,
          children: [
            for (final (verdict, label) in tabs)
              Semantics(
                selected: _only == verdict,
                button: true,
                child: InkWell(
                  onTap: () => setState(() => _only = verdict),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(width: 2, color: _only == verdict ? colors.fgNeutral : Colors.transparent),
                      ),
                    ),
                    child: Text(
                      label,
                      style: textTheme.bodyLarge?.copyWith(color: _only == verdict ? null : colors.fgSubtle),
                    ),
                  ),
                ),
              ),
          ],
        ),
        for (final (index, row) in _all ? picked : picked.take(_first))
          HomeRow(
            notice: row.notice,
            onTap: () => context.push('/notices/${row.notice.id}'),
            trailing: SaveButton(notice: row.notice),
            children: [
              if (index == 0)
                for (final condition in row.preview)
                  Row(
                    spacing: AppSpace.s4,
                    children: [
                      if (condition.result case final result?)
                        LineIcon(_resultIcon(result), size: 16, color: colors.fgSubtle),
                      Expanded(child: Text(condition.text, style: textTheme.labelSmall)),
                    ],
                  ),
              Text(keepWords(row.notice.title), style: textTheme.bodyLarge),
              Text('${row.verdict.label} · ${row.why}', style: textTheme.bodyMedium),
              Text(
                leftLabel(row.notice.applyEnd),
                style: textTheme.bodyMedium?.copyWith(
                  fontWeight: AppFont.bold,
                  color: row.notice.applyEnd == null ? null : colors.fgBrand,
                ),
              ),
            ],
          ),
        if (!_all && picked.length > _first)
          AppButton(
            label: '${picked.length - _first}개 더 보기',
            neutral: true,
            onPressed: () => setState(() => _all = true),
          ),
      ],
    );
  }

  String _resultIcon(ConditionResult result) => switch (result) {
    ConditionResult.match => checkIcon,
    ConditionResult.mismatch => noIcon,
    ConditionResult.unknown => unknownIcon,
  };
}
