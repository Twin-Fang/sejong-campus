import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../event/presentation/event_labels.dart';
import '../../../home/presentation/widgets/home_section.dart';
import '../../../me/domain/entities/mission.dart';
import '../../domain/entities/promotion.dart';
import '../promotion_labels.dart';

const _checkPath = 'M5 12.5l4.5 4.5L19 7.5';
const _dot = 32.0;

/// 참여 방법의 한 단계. [onGo]가 있으면 하러 가는 버튼을 둔다.
class PromotionStep extends StatelessWidget {
  const PromotionStep({
    super.key,
    required this.number,
    required this.title,
    required this.note,
    this.isDone = false,
    this.onGo,
  });

  final int number;
  final String title;
  final String note;
  final bool isDone;
  final VoidCallback? onGo;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final go = onGo == null ? null : AppButton(label: '하러 가기', neutral: true, compact: true, onPressed: onGo);
    final isLarge = usesLargeText(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
      child: Row(
        spacing: AppSpace.s14,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpace.s8,
              children: [
                MergeSemantics(
                  child: Row(
                    spacing: AppSpace.s14,
                    children: [
                      Container(
                        width: _dot,
                        height: _dot,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isDone ? colors.fgBrand : colors.bgNeutralWeak,
                        ),
                        child: isDone
                            ? const LineIcon(_checkPath, size: AppSpace.s20, color: AppColors.onSolid)
                            : FittedBox(
                                child: Text(
                                  '$number',
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: colors.fgNeutral,
                                    fontWeight: AppFont.bold,
                                  ),
                                ),
                              ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(keepWords(title), style: textTheme.bodyLarge),
                            Text(keepWords(note), style: textTheme.bodyMedium),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (isLarge) ?go,
              ],
            ),
          ),
          if (!isLarge) ?go,
        ],
      ),
    );
  }
}

/// 참여 조건. 조건이 없으면 비어 있다. [isOpen]이면 하러 가는 버튼을 둔다.
class ConditionStep extends StatelessWidget {
  const ConditionStep(this.promotion, {super.key, required this.now, required this.isOpen});

  final Promotion promotion;
  final DateTime now;
  final bool isOpen;

  @override
  Widget build(BuildContext context) {
    final condition = conditionOf(promotion.condition);
    if (condition == null) return const SizedBox.shrink();
    final isMet = promotion.isConditionMet;
    return PromotionStep(
      number: 1,
      isDone: isMet,
      title: condition.label,
      note: isMet ? '했어요' : '${atText(promotion.conditionSince, now)}부터 한 것만 세요',
      onGo: isMet || !isOpen ? null : () => context.push(condition.path),
    );
  }
}

/// 추첨에 참여하는 차례: 조건, 응모, 발표.
class RaffleSteps extends StatelessWidget {
  const RaffleSteps(this.promotion, {super.key, required this.now});

  final Promotion promotion;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final summary = promotion.summary, appliedAt = summary.mine?.appliedAt;
    final first = promotion.condition == PromotionCondition.none ? 1 : 2;
    return Column(
      children: [
        ConditionStep(promotion, now: now, isOpen: summary.stageAt(now) == PromotionStage.now && !summary.isStopped),
        PromotionStep(
          number: first,
          isDone: appliedAt != null,
          title: '응모하기',
          note: appliedAt == null ? '한 사람이 한 번 할 수 있어요' : '${atText(appliedAt, now)}에 응모했어요',
        ),
        PromotionStep(number: first + 1, title: '결과 보기', note: '${atText(summary.announceAt!, now)}에 알려 드려요'),
      ],
    );
  }
}

/// 크레딧 이벤트에 참여하는 차례: 현장 코드나 링크, 받기.
class CreditSteps extends StatelessWidget {
  const CreditSteps(this.credit, {super.key});

  final CreditEvent credit;

  @override
  Widget build(BuildContext context) {
    final isCode = credit.method == 'CODE', isClaimed = credit.state == MissionState.claimed;
    final isDone = isClaimed || credit.state == MissionState.ready;
    return Column(
      children: [
        PromotionStep(
          number: 1,
          isDone: isDone,
          title: isCode ? '현장에서 받은 코드 넣기' : '링크 열어 보기',
          note: isDone
              ? '했어요'
              : isCode
              ? '현장에서 코드를 받아 넣어요'
              : '앱 위에 열려요',
        ),
        PromotionStep(
          number: 2,
          isDone: isClaimed,
          title: '${creditText(credit.amount)} 받기',
          note: isClaimed ? '받았어요' : '먼저 받는 학생부터 줘요',
        ),
      ],
    );
  }
}
