import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/state_label.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../domain/entities/market_item.dart';
import '../market_labels.dart';
import 'market_photo.dart';
import 'people_count.dart';

const _groupPhotoSize = 72.0;

// 큰 글자에서도 시각이 한 줄에 들어가게 글자와 함께 넓어진다
const _timeWidth = 72.0;

/// 종류마다 먼저 보이는 것이 다른 목록의 글. 중고거래는 두 줄로 놓는 카드이고 나머지는 한 줄씩이다.
class MarketRow extends StatelessWidget {
  const MarketRow(this.item, {super.key});

  final MarketItem item;

  @override
  Widget build(BuildContext context) => _Tappable(
    item: item,
    child: switch (item.type) {
      MarketType.usedGoods => SaleCard(item),
      MarketType.groupBuy => _GroupRow(item),
      MarketType.meal => _MealRow(item),
      MarketType.errand => _ErrandRow(item),
    },
  );
}

class _Tappable extends StatelessWidget {
  const _Tappable({required this.item, required this.child});

  final MarketItem item;
  final Widget child;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      button: true,
      child: InkWell(onTap: () => context.push('/market/${item.id}'), child: child),
    ),
  );
}

/// 사진과 가격이 먼저인 중고거래. [short]면 홈에 옆으로 늘어놓아 제목이 한 줄이고 분류를 뺀다.
class SaleCard extends StatelessWidget {
  const SaleCard(this.item, {super.key, this.short = false});

  final MarketItem item;
  final bool short;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MarketPhoto(item),
        const SizedBox(height: AppSpace.s10),
        Text(
          short ? item.title : keepWords(item.title),
          maxLines: short ? 1 : null,
          overflow: short ? TextOverflow.ellipsis : null,
          style: textTheme.bodyLarge?.copyWith(fontSize: short ? AppFont.s15 : null),
        ),
        Wrap(
          spacing: AppSpace.s8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (item.status != SaleStatus.onSale) StateLabel(item.status.label),
            Text(keepWords(item.priceText), style: textTheme.titleLarge),
          ],
        ),
        Text(
          keepWords([if (item.brandNew) '새 제품', if (!short) ?item.category?.label, ago(item.createdAt)].join(' · ')),
          style: textTheme.bodyMedium,
        ),
      ],
    );
  }
}

/// 홈에 옆으로 늘어놓는 중고거래 하나.
class SaleRailCard extends StatelessWidget {
  const SaleRailCard(this.item, {super.key});

  final MarketItem item;

  @override
  Widget build(BuildContext context) => SizedBox(
    // 큰 글자에서도 금액이 한 줄에 들어가게 넓힌다
    width: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.5).scale(136),
    child: _Tappable(item: item, child: SaleCard(item, short: true)),
  );
}

/// 1명이 낼 돈과 모인 인원, 마감.
class _GroupRow extends StatelessWidget {
  const _GroupRow(this.item);

  final MarketItem item;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final deadline = item.deadline!;
    final strong = textTheme.bodyMedium?.copyWith(fontWeight: AppFont.bold, color: colors.fgNeutral);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            spacing: AppSpace.s14,
            children: [
              MarketPhoto(item, size: _groupPhotoSize),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(keepWords(item.title), style: textTheme.bodyLarge),
                    _LabeledPrice(label: '1명에', price: item.priceText),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s14),
          PeopleBar(count: item.participantCount, capacity: item.capacity!),
          const SizedBox(height: AppSpace.s8),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: AppSpace.s8,
            children: [
              Text(item.gatheredText, style: strong),
              Text(
                keepWords(untilText(deadline)),
                style: isToday(deadline) ? strong?.copyWith(color: colors.fgBrand) : strong,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 먹는 시각과 남은 자리.
class _MealRow extends StatelessWidget {
  const _MealRow(this.item);

  final MarketItem item;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpace.s12,
        children: [
          SizedBox(
            width: MediaQuery.textScalerOf(context).scale(_timeWidth),
            child: Text(
              clockText(item.deadline!),
              style: textTheme.titleLarge?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(keepWords(item.title), style: textTheme.titleLarge),
                Text(keepWords(item.place), style: textTheme.bodyMedium),
                const SizedBox(height: AppSpace.s6),
                Wrap(
                  spacing: AppSpace.s8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SeatDots(count: item.participantCount, capacity: item.capacity!),
                    Text(
                      seatsLeftText(item.seatsLeft),
                      style: textTheme.bodyMedium?.copyWith(
                        fontWeight: AppFont.bold,
                        color: item.seatsLeft == 1 ? colors.fgBrand : colors.fgNeutral,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 사례금과 언제까지.
class _ErrandRow extends StatelessWidget {
  const _ErrandRow(this.item);

  final MarketItem item;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final deadline = item.deadline!;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: AppSpace.s8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _LabeledPrice(label: '사례금', price: item.priceText),
              Text(
                keepWords(untilText(deadline)),
                style: textTheme.bodyMedium?.copyWith(
                  fontWeight: AppFont.bold,
                  color: isToday(deadline) ? colors.fgBrand : colors.fgNeutral,
                ),
              ),
            ],
          ),
          Text(keepWords(item.title), style: textTheme.bodyLarge),
          Text(
            [ago(item.createdAt), if (item.participantCount > 0) '${item.participantCount}명이 해보겠다고 했어요'].join(' · '),
            style: textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}

/// "1명에 3,900원"처럼 작은 이름표가 붙은 금액.
class _LabeledPrice extends StatelessWidget {
  const _LabeledPrice({required this.label, required this.price});

  final String label;
  final String price;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Text.rich(
      TextSpan(
        text: '$label ',
        style: textTheme.bodyMedium,
        children: [TextSpan(text: keepWords(price), style: textTheme.headlineSmall)],
      ),
    );
  }
}
