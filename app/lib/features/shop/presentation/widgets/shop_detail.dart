import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../market/presentation/widgets/detail_body.dart' show DetailFacts;
import '../../domain/entities/shop.dart';
import '../providers/place_book.dart';
import '../shop_labels.dart';
import 'shop_map.dart';
import 'shop_parts.dart';

/// 옅은 주황 바탕. 제휴와 받은 추천을 담는다.
const shopTone = Color(0xFFFFF4E6);

/// 가게와 요청의 화면이 함께 쓰는 맨 위: 사진 자리, 이름, 구역과 종류.
class ShopHead extends ConsumerWidget {
  const ShopHead(this.shop, {super.key, this.photo});

  final Shop shop;
  final ShopPhoto? photo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final name = watchPlace(ref, shop).place?.name ?? shop.query;
    return Padding(
      padding: shopSide,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.r4),
            child: SizedBox(
              height: 200,
              width: double.infinity,
              child: ShopFace(kind: shop.kind, photo: photo, iconSize: 72, label: photo == null ? '' : '$name 사진'),
            ),
          ),
          const SizedBox(height: AppSpace.s16),
          Semantics(header: true, child: ShopName(shop, style: textTheme.headlineMedium)),
          const SizedBox(height: AppSpace.s4),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpace.s6,
            children: [
              if (!ShopTags(shop).isEmpty) ShopTags(shop),
              Text(shop.aboutText, style: textTheme.bodyMedium),
            ],
          ),
        ],
      ),
    );
  }
}

/// 지도와 주소, 카카오맵으로 가는 링크. 이름을 받지 못했으면 지도 대신 까닭을 보인다.
class ShopWhere extends ConsumerWidget {
  const ShopWhere(this.shop, {super.key, this.menus = const []});

  final Shop shop;
  final List<String> menus;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final (:place, :isLost) = watchPlace(ref, shop);
    final facts = [
      if (place != null)
        ('있는 곳', Text(keepWords(place.address), style: textTheme.bodyLarge))
      else if (!isLost)
        ('있는 곳', const Skeleton(width: 180)),
      if (menus.isNotEmpty) ('추천 메뉴', Text(keepWords(menus.join(', ')), style: textTheme.bodyLarge)),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (place != null) ShopMap(key: ValueKey(place), place: place, kind: shop.kind, hasDeal: shop.deal != null),
        if (facts.isNotEmpty) DetailFacts(facts),
        if (place == null && isLost)
          const Padding(
            padding: EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s16, AppSpace.s20, 0),
            child: ShopHint('카카오맵에서 가게 이름을 불러오지 못해, 추천할 때 쓴 검색어를 보여 드려요.'),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s12, AppSpace.s20, 0),
          child: MergeSemantics(
            child: Semantics(
              link: true,
              child: Material(
                color: context.colors.bgNeutralWeak,
                borderRadius: BorderRadius.circular(AppRadius.r4),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => openKakao(context, shop.placeUrl),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('카카오맵에서 보기', style: textTheme.bodyLarge),
                              Text(keepWords('여는 시간과 전화번호를 볼 수 있어요'), style: textTheme.bodyMedium),
                            ],
                          ),
                        ),
                        LineIcon(nextPath, size: 20, color: context.colors.fgSubtle),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// 옅은 주황 상자. [isFaded]면 회색이다.
class ShopBox extends StatelessWidget {
  const ShopBox({super.key, required this.children, this.isFaded = false});

  final List<Widget> children;
  final bool isFaded;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s12, AppSpace.s20, 0),
    padding: const EdgeInsets.all(AppSpace.s20),
    decoration: BoxDecoration(
      color: isFaded ? context.colors.bgNeutralWeak : shopTone,
      borderRadius: BorderRadius.circular(AppRadius.r6),
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: AppSpace.s4, children: children),
  );
}

/// 아래에 이어지는 구역의 제목 줄. 오른쪽에 할 일이 있을 수 있다.
class ShopSectionTitle extends StatelessWidget {
  const ShopSectionTitle(this.title, {super.key, this.action, this.onAction});

  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppSpace.s28),
        Container(height: 8, color: context.colors.bgNeutralWeak),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s12, AppSpace.s20, 0),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpace.s8,
              children: [
                Semantics(header: true, child: Text(title, style: textTheme.titleLarge)),
                if (action case final action?)
                  TextButton(
                    onPressed: onAction,
                    style: TextButton.styleFrom(
                      foregroundColor: context.colors.fgMuted,
                      minimumSize: const Size(44, 44),
                      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4),
                    ),
                    child: Text(
                      action,
                      style: textTheme.labelLarge?.copyWith(fontSize: 15, decoration: TextDecoration.underline),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// 화면을 열 때 이름을 물어본다. 앞서 답을 받지 못한 것도 다시 묻는다.
mixin BringsPlace<W extends ConsumerStatefulWidget> on ConsumerState<W> {
  Shop get shownShop;

  Future<void> bringPlace() => ref.read(placeBookProvider.notifier).bring([shownShop], again: true);

  @override
  void initState() {
    super.initState();
    bringPlace();
  }
}
