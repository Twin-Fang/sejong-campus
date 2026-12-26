import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/links/open_link.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../feed/presentation/widgets/feed_photo.dart';
import '../../domain/entities/shop.dart';
import '../providers/place_book.dart';
import '../shop_labels.dart';

const shopSide = EdgeInsets.symmetric(horizontal: AppSpace.s20);
const _tagColor = Color(0xFFA4470A);
const _tagTone = Color(0xFFFFF4E6);

/// 이름을 받는 동안 자리를 채우는 덩어리의 높이.
const _nameHeight = 18.0;

/// [index]번째 줄이 보일 때, 그 줄이 든 20곳의 이름을 한 번에 물어본다.
void bringAround(WidgetRef ref, List<Shop> shops, int index) {
  final start = index ~/ liveBatch * liveBatch;
  ref.read(placeBookProvider.notifier).bring(shops.skip(start).take(liveBatch));
}

ShownPlace watchPlace(WidgetRef ref, Shop shop) =>
    ref.watch(shownPlaceProvider((shopId: shop.id, placeId: shop.placeId)));

/// 카카오맵의 이름. 찾지 못했으면 가게를 고를 때 친 말을 보인다.
class ShopName extends ConsumerWidget {
  const ShopName(this.shop, {super.key, required this.style});

  final Shop shop;
  final TextStyle? style;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (:place, :isLost) = watchPlace(ref, shop);
    if (place == null && !isLost) return const Skeleton(width: 120, height: _nameHeight);
    return Text(place?.name ?? shop.query, style: style);
  }
}

/// 술집과 광고는 이름 곁에 분명히 적는다.
class ShopTags extends StatelessWidget {
  const ShopTags(this.shop, {super.key});

  final Shop shop;

  List<String> get _tags => [if (shop.kind == ShopKind.bar) '19세부터', if (shop.isAd) '광고'];

  /// 적을 것이 있는지. 없으면 자리와 사이 띄우기도 없게 넣지 않는다.
  bool get isEmpty => _tags.isEmpty;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: AppSpace.s6,
    children: [
      for (final text in _tags)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s8, vertical: AppSpace.s2),
          decoration: BoxDecoration(color: _tagTone, borderRadius: BorderRadius.circular(AppRadius.r1)),
          child: Text(
            text,
            style: const TextStyle(fontSize: AppFont.s12, fontWeight: AppFont.bold, color: _tagColor),
          ),
        ),
    ],
  );
}

/// 가게의 사진 자리. 사진이 없으면 종류의 그림을 보인다. 크기는 부모가 정한다.
class ShopFace extends StatelessWidget {
  const ShopFace({super.key, required this.kind, this.photo, this.iconSize = 32, this.label = ''});

  /// 학교 주변 매장이 아닌 제휴면 null이다.
  final ShopKind? kind;
  final ShopPhoto? photo;
  final double iconSize;
  final String label;

  @override
  Widget build(BuildContext context) {
    final (tone, ink) = kind?.tone ?? etcTone;
    return ColoredBox(
      color: tone,
      child: switch (photo) {
        final photo? => ShopPhotoImage(photo, label: label),
        null => Center(
          child: LineIcon(kind?.icon ?? ticketPath, size: iconSize, color: ink),
        ),
      },
    );
  }
}

/// 제휴의 사진은 누구나 보는 주소이고, 한 줄에 붙은 사진과 방금 올린 사진은 로그인해야 받는다.
class ShopPhotoImage extends StatelessWidget {
  const ShopPhotoImage(this.photo, {super.key, required this.label});

  final ShopPhoto photo;
  final String label;

  @override
  Widget build(BuildContext context) => photo.url.startsWith('/')
      ? FeedPhoto(photo.url, label: label, small: true)
      : Image.network(
          photo.url,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          semanticLabel: label.isEmpty ? null : label,
          excludeFromSemantics: label.isEmpty,
          errorBuilder: (_, _, _) => const SizedBox.shrink(),
        );
}

/// 카카오맵의 가게 화면으로 간다. 앱 밖으로 나간다.
Future<void> openKakao(BuildContext context, String url) async {
  final opened = await openOutsideApp(url);
  if (!opened && context.mounted) showErrorNotice(context, '지금은 열지 못했어요. 잠시 뒤 다시 시도해 주세요.');
}

/// 옅은 바탕에 적는 곁의 까닭.
class ShopHiddenNote extends StatelessWidget {
  const ShopHiddenNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.symmetric(vertical: AppSpace.s6),
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.s14, vertical: AppSpace.s10),
    decoration: BoxDecoration(color: _tagTone, borderRadius: BorderRadius.circular(AppRadius.r3)),
    child: Text(keepWords(text), style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: _tagColor)),
  );
}

/// 곁의 안내 한 줄.
class ShopHint extends StatelessWidget {
  const ShopHint(this.text, {super.key, this.live = false});

  final String text;

  /// 바뀌면 화면 낭독기가 읽는다.
  final bool live;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: live,
    child: Text(keepWords(text), style: Theme.of(context).textTheme.bodyMedium),
  );
}
