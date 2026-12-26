import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/format.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/section_failed.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../community/presentation/widgets/load_more_button.dart';
import '../../domain/entities/shop.dart';
import '../providers/place_book.dart' show liveBatch;
import '../shop_labels.dart';
import 'shop_parts.dart';
import 'shop_rows.dart';

Widget _box(Widget child) => SliverToBoxAdapter(
  child: Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s16),
    child: child,
  ),
);

/// 목록이 아직 없을 때: 받는 중이면 뼈대, 실패했으면 까닭과 "다시 시도하기".
Widget pendingShops(AsyncValue<Object?>? async, String failed, VoidCallback onRetry) => _box(
  async != null && async.hasError && !async.isLoading
      ? SectionFailed('$failed ${errorMessageOf(async.error!)}', onRetry: onRetry)
      : Semantics(
          label: '불러오고 있어요',
          child: const Column(
            children: [
              SkeletonRow(leading: 72, lines: [.5, .3, .7]),
              SkeletonRow(leading: 72, lines: [.4, .3, .6]),
              SkeletonRow(leading: 72, lines: [.6, .3, .7]),
            ],
          ),
        ),
);

/// 나누어 받은 목록의 줄들. 보이는 줄이 든 쪽의 이름만 물어본다.
List<Widget> pagedShops<T>(
  WidgetRef ref, {
  required ShopPage<T> page,
  required Shop Function(T item) shopOf,
  required Widget Function(T item) row,
  required Widget empty,
  required Future<void> Function() onMore,
  bool showsCount = false,
}) {
  final items = page.items;
  if (items.isEmpty) return [SliverToBoxAdapter(child: empty)];
  final shops = [for (final item in items) shopOf(item)];
  return [
    if (showsCount) SliverToBoxAdapter(child: _Count(page.total)),
    SliverList.separated(
      itemCount: items.length,
      separatorBuilder: (_, _) => const Divider(indent: AppSpace.s20, endIndent: AppSpace.s20),
      itemBuilder: (_, index) {
        bringAround(ref, shops, index);
        return row(items[index]);
      },
    ),
    if (page.hasNext)
      SliverToBoxAdapter(
        child: LoadMoreButton(label: '가게 더 보기', onLoad: onMore),
      ),
  ];
}

class _Count extends StatelessWidget {
  const _Count(this.total);

  final int total;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s12, AppSpace.s20, 0),
    child: Semantics(
      liveRegion: true,
      child: Text('${commaText(total)}곳', style: Theme.of(context).textTheme.bodyLarge),
    ),
  );
}

/// 가운데에 그림과 글, 버튼이 있는 빈 자리.
class ShopEmpty extends StatelessWidget {
  const ShopEmpty({
    super.key,
    this.icon = pinPath,
    required this.title,
    required this.text,
    this.action,
    this.onAction,
  });

  final String icon;
  final String title;
  final String text;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: 48),
      child: Column(
        spacing: AppSpace.s8,
        children: [
          LineIcon(icon, size: 48, color: context.colors.fgBrand),
          Semantics(
            header: true,
            child: Text(keepWords(title), textAlign: TextAlign.center, style: textTheme.titleLarge),
          ),
          Text(keepWords(text), textAlign: TextAlign.center, style: textTheme.bodyMedium),
          if (action case final action?)
            Padding(
              padding: const EdgeInsets.only(top: AppSpace.s12),
              child: AppButton(label: action, compact: true, onPressed: onAction),
            ),
        ],
      ),
    );
  }
}

/// 눌러서 더 보는 한 줄. 술집은 처음부터 보이지 않아 여기로 연다.
class BarsRow extends StatelessWidget {
  const BarsRow(this.label, {super.key, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          margin: shopSide,
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: context.colors.strokeWeak)),
          ),
          child: Row(
            spacing: AppSpace.s12,
            children: [
              const LineIcon(beerPath),
              Expanded(child: Text(label, style: Theme.of(context).textTheme.bodyLarge)),
              LineIcon(nextPath, size: 20, color: context.colors.fgSubtle),
            ],
          ),
        ),
      ),
    ),
  );
}

/// 묶음의 제목. 위에 굵은 선이 있다.
class ShopGroupTitle extends StatelessWidget {
  const ShopGroupTitle(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Container(
        height: 8,
        margin: const EdgeInsets.only(top: AppSpace.s12),
        color: context.colors.bgNeutralWeak,
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s20, AppSpace.s20, 0),
        child: Semantics(header: true, child: Text(title, style: Theme.of(context).textTheme.titleLarge)),
      ),
    ],
  );
}

/// 매장의 제휴, 그 밖의 제휴, 끝난 제휴를 나누어 보인다. 술집은 눌러야 보인다([showsBars]).
List<Widget> dealSlivers(
  WidgetRef ref, {
  required List<ShopDeal> deals,
  required String empty,
  required bool showsBars,
  required VoidCallback onShowBars,
}) {
  bool isBar(ShopDeal deal) => deal.shop?.kind == ShopKind.bar;
  final shown = [
    for (final deal in deals)
      if (showsBars || !isBar(deal)) deal,
  ];
  final hidden = deals.length - shown.length;
  final now = shown.where((deal) => !deal.isEnded && deal.shop != null).toList();
  final others = shown.where((deal) => !deal.isEnded && deal.shop == null).toList();
  final ended = shown.where((deal) => deal.isEnded).toList();
  return [
    _dealRows(ref, now),
    if (hidden > 0) SliverToBoxAdapter(child: BarsRow('술집 제휴 $hidden곳 보기', onTap: onShowBars)),
    if (deals.isEmpty) _box(ShopHint(empty)),
    if (others.isNotEmpty) ...[const SliverToBoxAdapter(child: ShopGroupTitle('그 밖의 제휴')), _dealRows(ref, others)],
    if (ended.isNotEmpty) ...[const SliverToBoxAdapter(child: ShopGroupTitle('끝난 제휴')), _dealRows(ref, ended)],
  ];
}

Widget _dealRows(WidgetRef ref, List<ShopDeal> deals) => SliverList.separated(
  itemCount: deals.length,
  separatorBuilder: (_, _) => const Divider(indent: AppSpace.s20, endIndent: AppSpace.s20),
  itemBuilder: (_, index) {
    bringDeals(ref, deals, index);
    return DealRow(deals[index]);
  },
);

/// [index]번째 제휴가 보일 때 그 둘레의 매장 이름을 물어본다.
void bringDeals(WidgetRef ref, List<ShopDeal> deals, int index) {
  final start = index ~/ liveBatch * liveBatch;
  bringAround(ref, [for (final deal in deals.skip(start).take(liveBatch)) ?deal.shop], 0);
}
