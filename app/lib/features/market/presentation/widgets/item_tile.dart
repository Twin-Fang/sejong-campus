import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../domain/entities/market_item.dart';
import '../market_labels.dart';

const _thumbSize = 88.0;
const _bookPath = 'M12 7c-2-1.6-4.6-2-7-1.6v12c2.4-.4 5 0 7 1.6 2-1.6 4.6-2 7-1.6v-12c-2.4-.4-5 0-7 1.6zM12 7v12';

/// 목록의 책 한 권. 거래가 끝난 책은 흐리게 보인다.
class ItemTile extends StatelessWidget {
  const ItemTile({super.key, required this.item});

  final MarketItem item;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final sold = item.status == SaleStatus.sold;
    final titleColor = sold ? colors.fgSubtle : colors.fgNeutral;
    final url = item.imageUrl;
    final empty = Center(child: LineIcon(_bookPath, size: 28, color: colors.fgSubtle));
    return InkWell(
      onTap: () => context.push('/market/${item.id}'),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpace.s16,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.r3),
              child: Container(
                width: _thumbSize,
                height: _thumbSize,
                color: colors.bgNeutralWeak,
                child: url == null
                    ? empty
                    : Opacity(
                        opacity: sold ? .5 : 1,
                        child: Image.network(url, fit: BoxFit.cover, errorBuilder: (_, _, _) => empty),
                      ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpace.s2,
                children: [
                  Text(item.title, style: textTheme.bodyLarge?.copyWith(color: titleColor)),
                  Text(
                    [if (item.course.isNotEmpty) item.course, item.condition.label, item.place].join(' · '),
                    style: textTheme.bodyMedium,
                  ),
                  Row(
                    spacing: AppSpace.s8,
                    children: [
                      if (item.status != SaleStatus.onSale) StatusBadge(item.status),
                      Flexible(
                        child: Text(priceText(item.price), style: textTheme.titleLarge?.copyWith(color: titleColor)),
                      ),
                    ],
                  ),
                  Text(
                    [
                      item.author,
                      agoText(item.createdAt),
                      if (item.commentCount > 0) '댓글 ${item.commentCount}',
                    ].join(' · '),
                    style: textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 거래 상태 알약.
class StatusBadge extends StatelessWidget {
  const StatusBadge(this.status, {super.key});

  final SaleStatus status;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: ShapeDecoration(color: context.colors.bgNeutralWeak, shape: const StadiumBorder()),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s8, vertical: AppSpace.s2),
      child: Text(status.label, style: Theme.of(context).textTheme.labelSmall),
    ),
  );
}
