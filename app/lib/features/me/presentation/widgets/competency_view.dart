import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_space.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/format.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/notice_snack_bar.dart';
import '../../domain/entities/competency.dart';
import '../providers/me_data_providers.dart';
import 'detail_layout.dart';
import 'me_view.dart';

/// 두드림 역량 점수: 회원 사이의 순위와, 역량마다 회원 평균과의 차이. 점수는 로그인할 때 서버가 받아 둔다.
class CompetencyView extends ConsumerStatefulWidget {
  const CompetencyView({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  ConsumerState<CompetencyView> createState() => _CompetencyViewState();
}

class _CompetencyViewState extends ConsumerState<CompetencyView> {
  AverageBase? _picked;
  bool _busy = false;

  Future<void> _agree() async {
    if (_busy) return;
    setState(() => _busy = true);
    final container = ProviderScope.containerOf(context);
    String? error;
    try {
      // 답에 본문이 없다. 점수는 다음 로그인 때 받는다
      await writeValue(container, competencyProvider, (repository) async {
        await repository.consentCompetency();
        return const Competency(consented: true);
      });
    } catch (caught) {
      error = errorMessageOf(caught);
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (error != null) showNotice(context, error);
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(competencyProvider);
    final competency = currentOf(async);
    if (competency == null) {
      return DetailPending(
        title: MeView.competency.title,
        onBack: widget.onBack,
        async: async,
        onRetry: () => ref.invalidate(competencyProvider),
      );
    }
    final result = competency.result;
    return DetailLayout(
      title: MeView.competency.title,
      onBack: widget.onBack,
      footer: [if (!competency.consented) AppButton(label: '동의하고 점수 받기', onPressed: _busy ? null : _agree)],
      children: result != null
          ? _scores(context, result)
          : [
              MutedText(
                competency.consented
                    ? '로그아웃한 뒤 다시 로그인하면 두드림에서 점수를 받아 와요.'
                    : '두드림의 내 역량 점수를 다른 회원들과 비교해 드려요. 다른 회원에게 내 이름과 학번은 보이지 않아요.',
              ),
            ],
    );
  }

  List<Widget> _scores(BuildContext context, CompetencyResult result) {
    final (:total, :scores, :ranking, :averages) = result;
    // 비교할 회원이 모인 기준이 없으면 평균 없이 내 점수만 보인다
    final picked = averages.where((average) => average.base == _picked).firstOrNull ?? averages.firstOrNull;
    // 기준을 바꿔도 내 막대의 길이가 그대로이게 모든 평균을 넣고 가장 큰 값을 100%로 잡는다
    final most = [
      for (final score in scores) score.mine,
      for (final average in averages) ...average.values.values,
    ].fold<double>(1, (most, value) => max(most, value.toDouble()));
    final gapToNext = ranking?.gapToNext;
    return [
      BigNumbers([
        if (ranking != null) (label: '회원 ${ranking.memberCount}명 가운데', value: '상위 ${ranking.topPercent}%'),
        (label: '역량 총점', value: commaText(total)),
      ]),
      const SizedBox(height: AppSpace.s8),
      MutedText(
        ranking == null
            ? '역량 점수를 받은 회원이 5명 모이면 내 순위와 평균도 보여 드려요.'
            : gapToNext == null
            ? '지금 1등이에요. 자리를 지켜 보세요.'
            : '${commaText(gapToNext)}점만 더 모으면 바로 위 경쟁자를 따라잡아요.',
      ),
      const SizedBox(height: AppSpace.s20),
      if (averages.length > 1) ...[
        Wrap(
          spacing: AppSpace.s8,
          runSpacing: AppSpace.s8,
          children: [for (final average in averages) _baseButton(context, average.base, average == picked)],
        ),
        const SizedBox(height: AppSpace.s8),
      ],
      for (final score in scores) _scoreRow(context, score, picked?.values[score.name], most),
      if (picked != null) ...[
        const SizedBox(height: AppSpace.s8),
        MutedText('진한 막대는 내 점수, 세로선은 ${picked.base.label} ${picked.memberCount}명 평균이에요.'),
      ],
      const SizedBox(height: AppSpace.s12),
      if (scores.isNotEmpty) MutedText(_strengths(scores, picked)),
    ];
  }

  String _strengths(List<CompetencyScore> scores, CompetencyAverage? picked) {
    double gap(CompetencyScore score) =>
        picked == null ? 0 : ((picked.values[score.name] ?? 0) - score.mine).toDouble();
    final best = scores.reduce((a, b) => b.mine > a.mine ? b : a);
    final short = scores.reduce((a, b) => gap(b) > gap(a) ? b : a);
    final strong = best.mine > 0
        ? '가장 강한 역량은 ${best.name}${RegExp(r'(사고|관리)$').hasMatch(best.name) ? '예요' : '이에요'}. '
        : '';
    if (picked == null) return strong.trim();
    if (gap(short) <= 0) return '$strong모든 역량이 평균 이상이에요.';
    if (short == best && best.mine > 0) return '$strong평균까지는 ${commaText(gap(short))}점 남았어요.';
    return '$strong평균까지 가장 많이 남은 역량은 ${short.name}, ${commaText(gap(short))}점이에요.';
  }

  // 보기를 바꾸는 버튼이라 고른 것은 검정으로 채운다
  Widget _baseButton(BuildContext context, AverageBase base, bool selected) {
    final colors = context.colors;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? colors.fgNeutral : colors.bgNeutralWeak,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => setState(() => _picked = base),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s10),
            child: Text(
              base.label,
              style: Theme.of(context).textTheme.labelLarge
                  ?.copyWith(color: selected ? colors.bgDefault : colors.fgNeutral),
            ),
          ),
        ),
      ),
    );
  }

  Widget _scoreRow(BuildContext context, CompetencyScore score, num? average, double most) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s10),
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.s6,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: AppSpace.s12,
              children: [
                Text(score.name, style: textTheme.bodyLarge),
                Text(
                  average == null ? '${commaText(score.mine)}점' : '${commaText(score.mine)} · 평균 ${commaText(average)}',
                  style: textTheme.bodyMedium,
                ),
              ],
            ),
            ExcludeSemantics(
              child: SizedBox(
                height: 12,
                child: Stack(
                  alignment: Alignment.centerLeft,
                  children: [
                    Container(
                      height: 8,
                      decoration: BoxDecoration(
                        color: colors.bgNeutralWeak,
                        borderRadius: BorderRadius.circular(AppRadius.r1),
                      ),
                    ),
                    FractionallySizedBox(
                      widthFactor: (score.mine / most).clamp(0, 1).toDouble(),
                      child: Container(
                        height: 8,
                        decoration: BoxDecoration(
                          color: colors.fgBrand,
                          borderRadius: BorderRadius.circular(AppRadius.r1),
                        ),
                      ),
                    ),
                    if (average != null)
                      Align(
                        alignment: Alignment((average / most).clamp(0, 1) * 2 - 1, 0),
                        child: Container(width: 2, height: 12, color: colors.fgNeutral),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
