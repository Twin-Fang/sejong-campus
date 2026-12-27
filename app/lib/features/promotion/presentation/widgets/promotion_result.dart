import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../event/presentation/event_labels.dart';
import '../../../intro/presentation/widgets/intro_art.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../domain/entities/promotion.dart';
import '../promotion_labels.dart';
import 'promotion_about.dart';

const _letterSize = 84.0;

/// 나의 결과.
class MyPromotionResult extends StatelessWidget {
  const MyPromotionResult(this.promotion, {super.key, required this.now});

  final PromotionSummary promotion;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isWon = promotion.mine?.state == PromotionOutcome.won;
    final (:big, :note) = myResultText(promotion, now);
    return MergeSemantics(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s28),
        decoration: BoxDecoration(
          color: isWon ? context.colors.bgBrandWeak : context.colors.bgNeutralWeak,
          borderRadius: BorderRadius.circular(AppRadius.r6),
        ),
        child: Column(
          children: [
            LetterArt(isWon ? 'S' : 'J', height: _letterSize),
            const SizedBox(height: AppSpace.s12),
            Text(keepWords(promotion.title), textAlign: TextAlign.center, style: textTheme.bodyMedium),
            Text(keepWords(big), textAlign: TextAlign.center, style: textTheme.headlineMedium),
            if (note != null) Text(keepWords(note), textAlign: TextAlign.center, style: textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }
}

/// 받은 학생과 뽑은 과정, 다시 뽑은 기록. 이름은 서버가 가려서 준다.
class PromotionWinners extends StatelessWidget {
  const PromotionWinners(this.promotion, {super.key, required this.now});

  final Promotion promotion;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final (:decidedAt, :applicantCount, :prizes, :redraws) = promotion.result!;
    final isRaffle = promotion.summary.kind == PromotionKind.raffle, appliedAt = promotion.summary.mine?.appliedAt;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PromotionSection(
          title: isRaffle ? '당첨한 학생' : '받은 학생',
          children: [
            for (final prize in prizes) ...[
              const SizedBox(height: AppSpace.s8),
              Text(keepWords('${prize.name} ${peopleText(prize.people.length)}'), style: textTheme.bodyLarge),
              for (final (:label, :isMe) in prize.people)
                Text(
                  keepWords(isMe ? '$label (나)' : label),
                  style: isMe
                      ? textTheme.bodyMedium?.copyWith(color: context.colors.fgBrand, fontWeight: AppFont.bold)
                      : textTheme.bodyMedium,
                ),
            ],
          ],
        ),
        const SectionGap(),
        PromotionSection(
          title: isRaffle ? '이렇게 뽑았어요' : '이렇게 정했어요',
          children: [
            PromotionFacts([
              if (isRaffle) ...[
                ('응모한 학생', peopleText(applicantCount)),
                ('뽑은 때', atText(decidedAt!, now)),
                ('뽑은 방법', '서버가 무작위로 뽑았어요'),
              ] else ...[
                ('누른 학생', peopleText(applicantCount)),
                ('정한 방법', '서버에 먼저 닿은 순서로 줬어요'),
              ],
              if (appliedAt != null) ('내가 응모한 때', atText(appliedAt, now)),
            ]),
          ],
        ),
        if (redraws.isNotEmpty)
          PromotionSection(
            title: '다시 뽑은 기록',
            children: [
              for (final redraw in redraws)
                MergeSemantics(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(keepWords('${redraw.prizeName} ${peopleText(redraw.count)}'), style: textTheme.bodyLarge),
                        Text(
                          keepWords('${atText(redraw.drawnAt, now)} · ${redraw.reason}'),
                          style: textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        const SectionGap(),
      ],
    );
  }
}
