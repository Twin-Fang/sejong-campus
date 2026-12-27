import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/state_label.dart';
import '../../../community/presentation/community_labels.dart';
import '../../domain/entities/market_item.dart';
import '../market_labels.dart';
import 'market_photo.dart';

/// 사진과 가격이 먼저인 중고거래. 첫 소개 화면의 장터 그림에 쓴다.
class SaleCard extends StatelessWidget {
  const SaleCard(this.item, {super.key});

  final MarketItem item;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MarketPhoto(item),
        const SizedBox(height: AppSpace.s10),
        Text(keepWords(item.title), style: textTheme.bodyLarge),
        Wrap(
          spacing: AppSpace.s8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (item.status != SaleStatus.onSale) StateLabel(item.status.label),
            Text(keepWords(item.priceText), style: textTheme.titleLarge),
          ],
        ),
        Text(
          keepWords([if (item.brandNew) '새 제품', ?item.category?.label, ago(item.createdAt)].join(' · ')),
          style: textTheme.bodyMedium,
        ),
      ],
    );
  }
}
