import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/format.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../domain/entities/shop.dart';
import '../shop_labels.dart';
import 'shop_parts.dart';

const _faceSize = 72.0;
const _photoSize = 104.0;

/// 이름을 받지 못한 줄 아래에 놓는 카카오맵 링크.
class _PlaceLink extends ConsumerWidget {
  const _PlaceLink(this.shop, {required this.indent});

  final Shop shop;
  final double indent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (:place, :isLost) = watchPlace(ref, shop);
    if (place != null || !isLost) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(left: AppSpace.s20 + indent + AppSpace.s14),
      child: AppLinkButton(label: '카카오맵에서 가게 보기', onPressed: () => openKakao(context, shop.placeUrl)),
    );
  }
}

/// 왼쪽에 그림, 오른쪽에 글이 있는 한 줄. [onTap]이 없으면 누를 수 없다.
class _Row extends StatelessWidget {
  const _Row({
    required this.face,
    required this.size,
    required this.children,
    required this.onTap,
    this.isFaded = false,
  });

  final Widget face;
  final double size;
  final List<Widget> children;
  final VoidCallback? onTap;
  final bool isFaded;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      button: onTap != null,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s14),
          child: Row(
            spacing: AppSpace.s14,
            children: [
              Opacity(
                opacity: isFaded ? .5 : 1,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.r4),
                  child: SizedBox.square(dimension: size, child: face),
                ),
              ),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: AppSpace.s2, children: children),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// 추천 맛집의 한 줄.
class ShopRow extends ConsumerWidget {
  const ShopRow(this.shop, {super.key});

  final Shop shop;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final (:place, :isLost) = watchPlace(ref, shop);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Row(
          face: ShopFace(kind: shop.kind),
          size: _faceSize,
          onTap: () => context.push(shop.path),
          children: [
            ShopName(shop, style: textTheme.bodyLarge?.copyWith(fontWeight: AppFont.bold)),
            if (!ShopTags(shop).isEmpty) ShopTags(shop),
            Text(shop.aboutText, style: textTheme.bodyMedium),
            if (place != null)
              Text(place.address, style: textTheme.bodyMedium)
            else if (!isLost)
              const Skeleton(width: 180, height: 14),
            if (shop.againCount > 0) Text('${commaText(shop.againCount)}명이 또 갈래요', style: textTheme.bodyMedium),
          ],
        ),
        _PlaceLink(shop, indent: _faceSize),
      ],
    );
  }
}

/// 추천받는 중인 가게의 한 줄.
class RequestRow extends StatelessWidget {
  const RequestRow(this.request, {super.key});

  final ShopRequest request;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final ShopRequest(:shop, :review, :votes, :required, :expiresAt) = request;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Row(
          face: ShopFace(kind: shop.kind),
          size: _faceSize,
          onTap: () => context.push('$shopRequestsPath/${request.id}'),
          children: [
            Text(switch (request.state) {
              ShopRequestState.open => '추천 $votes/$required · ${timeLeftText(expiresAt)}',
              ShopRequestState.closed => '요청을 내렸어요',
              _ => '추천을 다 받지 못했어요',
            }, style: textTheme.bodyMedium?.copyWith(color: context.colors.fgBrand, fontWeight: AppFont.bold)),
            ShopName(shop, style: textTheme.bodyLarge?.copyWith(fontWeight: AppFont.bold)),
            if (!ShopTags(shop).isEmpty) ShopTags(shop),
            Text(shop.aboutText, style: textTheme.bodyMedium),
            if (review != null) Text(keepWords('“${review.content}”'), style: textTheme.bodyMedium),
          ],
        ),
        _PlaceLink(shop, indent: _faceSize),
      ],
    );
  }
}

/// 제휴 한 줄. 매장이 없는 제휴는 갈 화면이 없어 올린 단체로 간다. [canOpen]이 거짓이면 누를 수 없다.
class DealRow extends StatelessWidget {
  const DealRow(this.deal, {super.key, this.canOpen = true});

  final ShopDeal deal;
  final bool canOpen;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final ShopDeal(:shop, :account, :endsOn, :isEnded) = deal;
    final nameStyle = textTheme.bodyLarge?.copyWith(fontWeight: AppFont.bold);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Row(
          face: ShopFace(kind: shop?.kind, photo: deal.photo, iconSize: 40),
          size: _photoSize,
          isFaded: isEnded,
          onTap: canOpen ? () => context.push(shop?.path ?? '/community/accounts/${account.id}?tab=deals') : null,
          children: [
            Text(shop?.aboutText ?? account.name, style: textTheme.bodyMedium),
            if (shop == null) Text(deal.name, style: nameStyle) else ShopName(shop, style: nameStyle),
            if (shop != null && !ShopTags(shop).isEmpty) ShopTags(shop),
            Text(
              keepWords(deal.benefit),
              style: textTheme.titleLarge?.copyWith(color: isEnded ? context.colors.fgMuted : context.colors.fgBrand),
            ),
            if (deal.terms.isNotEmpty) Text(keepWords(deal.terms), style: textTheme.bodyMedium),
            if (endsOn != null) Text('${endsText(endsOn)}${isEnded ? ' 했어요' : ''}', style: textTheme.bodyMedium),
          ],
        ),
        if (shop != null) _PlaceLink(shop, indent: _photoSize),
      ],
    );
  }
}
