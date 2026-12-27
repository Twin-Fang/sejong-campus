import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_space.dart';
import '../../domain/entities/market_item.dart';
import '../market_look.dart';
import '../providers/market_data_providers.dart';
import 'market_parts.dart';
import 'market_tile.dart';

/// 글 아래의 비슷한 물건. 글을 먼저 보이고 따로 받는다. 없거나 받지 못하면 제목까지 보이지 않는다.
class SimilarItems extends ConsumerWidget {
  const SimilarItems({super.key, required this.of});

  final MarketItem of;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(itemsLikeProvider(of.id)).value ?? const [];
    if (items.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(MarketSize.side, AppSpace.s8, MarketSize.side, AppSpace.s24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Divider(),
          const SizedBox(height: AppSpace.s24),
          Semantics(
            header: true,
            child: Text(of.type == MarketType.errand ? '비슷한 글' : '비슷한 물건', style: MarketText.section),
          ),
          for (var row = 0; row < items.length; row += 2) ...[
            SizedBox(height: row == 0 ? AppSpace.s16 : AppSpace.s24),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpace.s10,
              children: [
                for (final index in [row, row + 1])
                  Expanded(child: index < items.length ? _cell(context, items[index]) : const SizedBox()),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _cell(BuildContext context, MarketItem item) => MergeSemantics(
    child: Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => context.push('/market/${item.id}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TilePhoto(item, ratio: 4 / 3, iconSize: 40),
            const SizedBox(height: AppSpace.s8),
            Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: MarketText.cellName),
            const SizedBox(height: AppSpace.s2),
            PriceLine(item, style: MarketText.cellPrice),
          ],
        ),
      ),
    ),
  );
}
