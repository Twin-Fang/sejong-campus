import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../event/presentation/event_labels.dart';
import '../../../home/presentation/widgets/home_section.dart';
import '../../domain/entities/promotion.dart';
import '../promotion_labels.dart';

/// 이벤트 화면의 한 덩어리.
class PromotionSection extends StatelessWidget {
  const PromotionSection({super.key, required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s24, AppSpace.s20, AppSpace.s16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(header: true, child: Text(title, style: Theme.of(context).textTheme.titleLarge)),
        const SizedBox(height: AppSpace.s4),
        ...children,
      ],
    ),
  );
}

/// 이름은 왼쪽, 값은 오른쪽에 놓는 줄들. 큰 글자에서는 값을 이름 아래에 둔다.
class PromotionFacts extends StatelessWidget {
  const PromotionFacts(this.rows, {super.key, this.hasLongNames = false});

  final List<(String, String)> rows;

  /// 경품처럼 이름이 길고 값이 짧은 줄이다. 줄이 바뀌는 쪽이 이름이 된다.
  final bool hasLongNames;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isLarge = usesLargeText(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, (name, value)) in rows.indexed) ...[
          if (index > 0) const Divider(),
          MergeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
              child: isLarge
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(keepWords(name), style: textTheme.bodyMedium),
                        Text(keepWords(value), style: textTheme.bodyLarge),
                      ],
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      spacing: AppSpace.s20,
                      children: [
                        if (hasLongNames) ...[
                          Expanded(child: Text(keepWords(name), style: textTheme.bodyLarge)),
                          Text(keepWords(value), style: textTheme.bodyLarge),
                        ] else ...[
                          Text(keepWords(name), style: textTheme.bodyMedium),
                          Expanded(
                            child: Text(keepWords(value), textAlign: TextAlign.end, style: textTheme.bodyLarge),
                          ),
                        ],
                      ],
                    ),
            ),
          ),
        ],
      ],
    );
  }
}

/// 경품마다 몇 명에게 주는지. 크레딧 이벤트에는 없다.
class PromotionPrizes extends StatelessWidget {
  const PromotionPrizes(this.prizes, {super.key});

  final List<PromotionPrize> prizes;

  @override
  Widget build(BuildContext context) => PromotionSection(
    title: '경품',
    children: [
      PromotionFacts([for (final prize in prizes) (prize.name, peopleText(prize.quantity))], hasLongNames: true),
    ],
  );
}

/// 기간, 발표, 받는 기한처럼 알아 둘 것.
class PromotionTerms extends StatelessWidget {
  const PromotionTerms(this.promotion, {super.key, required this.now});

  final Promotion promotion;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final Promotion(:claimBy, summary: PromotionSummary(:kind, :prizes, :startsAt, :endsAt, :announceAt, :credit)) =
        promotion;
    return PromotionSection(
      title: '알아 둘 것',
      children: [
        PromotionFacts([
          ('기간', '${atText(startsAt, now)} ~ ${atText(endsAt, now)}'),
          if (announceAt != null) ('발표', atText(announceAt, now)),
          if (kind == PromotionKind.firstCome) ('받는 법', '먼저 누른 순서로, 한 사람이 하나'),
          if (credit != null) ...[('크레딧', creditText(credit.amount)), ('인원', '먼저 받는 ${peopleText(credit.claimLimit)}')],
          ('참여', '돈이나 크레딧을 쓰지 않아요'),
          // 선착순 기프티콘은 바로 받아서 기한이 없다
          if (claimBy != null &&
              (kind == PromotionKind.raffle || prizes.any((it) => it.delivery == PrizeDelivery.shipping)))
            ('받는 기한', '${atText(claimBy, now)}까지'),
        ]),
      ],
    );
  }
}

/// App Store 심사 지침 5.3.2: 앱 안에 공식 규칙을 두고 Apple이 후원하지 않는다고 분명히 적는다.
class PromotionRuleNote extends StatelessWidget {
  const PromotionRuleNote({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          keepWords('이 이벤트는 세종캠퍼스가 열어요. Apple과 Google은 후원하지 않고 관계도 없어요.'),
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        AppLinkButton(label: '공식 규칙 보기', arrow: true, onPressed: () => context.push('/promotions/rules')),
      ],
    ),
  );
}
