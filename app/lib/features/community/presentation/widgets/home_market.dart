import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/dio_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/state_label.dart';
import '../../../market/domain/entities/market_item.dart';
import '../../../market/market_providers.dart';
import '../../../market/presentation/market_labels.dart';
import '../../../market/presentation/widgets/market_photo.dart';
import 'home_part.dart';

const _maxItems = 6;

// 물건이 이보다 적으면 줄 끝에서 올리기를 권한다
const _fewItems = 3;
const _cellWidth = 128.0;
const _addPath = 'M12 5v14M5 12h14';

// 사진과 값으로 고를 수 있는 종류. 웹의 첫 화면과 같다
const _types = [MarketType.usedGoods, MarketType.groupBuy];

/// 첫 화면에 보일 장터의 새 글.
final communityMarketProvider = FutureProvider.autoDispose<List<MarketItem>>((ref) async {
  ref.watch(sessionTokenProvider);
  final repository = ref.watch(marketRepositoryProvider);
  final found = await Future.wait([
    for (final type in _types) repository.getItems(type: type, category: null, query: '', page: 0, size: _maxItems),
  ]);
  return ([
    for (final list in found) ...list.items,
  ]..sort((a, b) => b.createdAt.compareTo(a.createdAt))).take(_maxItems).toList();
});

class CommunityMarket extends ConsumerWidget {
  const CommunityMarket({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      HomePartTitle(title: '장터', description: '새로 올라온 물건이에요', onTap: () => context.push('/market')),
      HomePart(
        value: ref.watch(communityMarketProvider),
        onRetry: () => ref.invalidate(communityMarketProvider),
        errorText: '장터 글을 불러오지 못했어요',
        builder: (items) => HomeRail(
          spacing: AppSpace.s12,
          children: [for (final item in items) _ItemCell(item), if (items.length < _fewItems) const _AddCell()],
        ),
      ),
    ],
  );
}

/// 이용에 동의하기 전의 장터 자리. 장터를 열면 동의 화면이 먼저 나온다.
class LockedMarket extends StatelessWidget {
  const LockedMarket({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpace.s12),
    child: HomePartTitle(title: '장터', description: '이용 규칙에 동의하면 볼 수 있어요', onTap: () => context.push('/market')),
  );
}

class _ItemCell extends StatelessWidget {
  const _ItemCell(this.item);

  final MarketItem item;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return _Cell(
      path: '/market/${item.id}',
      photo: MarketPhoto(item),
      title: item.title,
      below: Wrap(
        spacing: AppSpace.s6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (item.status == SaleStatus.reserved) StateLabel(item.status.label),
          // 공동구매의 금액은 물건값이 아니라 한 사람이 낼 돈이다
          if (item.type == MarketType.groupBuy) Text('1명에', style: textTheme.bodyMedium),
          Text(
            item.priceText,
            style: textTheme.bodyLarge?.copyWith(fontSize: AppFont.s15, fontWeight: AppFont.extraBold),
          ),
        ],
      ),
    );
  }
}

class _AddCell extends StatelessWidget {
  const _AddCell();

  @override
  Widget build(BuildContext context) => _Cell(
    path: '/market/write',
    photo: AspectRatio(
      aspectRatio: 1,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: context.colors.bgNeutralWeak,
          borderRadius: BorderRadius.circular(AppRadius.r3),
        ),
        child: Center(child: LineIcon(_addPath, size: 28, color: context.colors.fgSubtle)),
      ),
    ),
    title: '내 물건 올리기',
  );
}

class _Cell extends StatelessWidget {
  const _Cell({required this.path, required this.photo, required this.title, this.below});

  final String path;
  final Widget photo;
  final String title;
  final Widget? below;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      button: true,
      child: InkWell(
        onTap: () => context.push(path),
        child: SizedBox(
          // 큰 글자에서도 금액이 한 줄에 들어가게 넓힌다
          width: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.5).scale(_cellWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              photo,
              const SizedBox(height: AppSpace.s8),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontSize: AppFont.s15),
              ),
              ?below,
            ],
          ),
        ),
      ),
    ),
  );
}
