import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../domain/entities/market_item.dart';
import '../market_labels.dart';
import '../market_look.dart';
import 'market_parts.dart';
import 'market_photo.dart';

const _peoplePath =
    'M9 5a3 3 0 1 0 0 6a3 3 0 1 0 0-6M3.5 19a5.5 5.5 0 0 1 11 0M15.5 5.4a3 3 0 0 1 0 5.2M17 14.2a5.5 5.5 0 0 1 3.5 4.8';

/// 목록의 한 줄. 심부름은 사진이 없어 글만 넓게 쓰고, 종류가 섞인 목록([mixed])이면 종류 이름도 적는다.
class MarketTile extends StatelessWidget {
  const MarketTile(this.item, {super.key, this.mixed = false});

  final MarketItem item;
  final bool mixed;

  String? get _people => switch (item.type) {
    MarketType.usedGoods => null,
    MarketType.groupBuy => item.gatheredText,
    MarketType.errand => item.participantCount == 0 ? null : '${item.participantCount}명이 지원했어요',
  };

  @override
  Widget build(BuildContext context) {
    final hasPhoto = item.type != MarketType.errand;
    final people = _people;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: () => context.push('/market/${item.id}'),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: MarketSize.side, vertical: AppSpace.s16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: MarketSize.photoGap,
              children: [
                if (hasPhoto) TilePhoto(item, size: MarketSize.photo, iconSize: 40),
                Expanded(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: hasPhoto ? MarketSize.photo : 0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TileText(item, mixed: mixed),
                        if (people != null)
                          Padding(
                            padding: const EdgeInsets.only(top: AppSpace.s4),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              spacing: 3,
                              children: [
                                LineIcon(_peoplePath, size: 16, color: context.colors.fgPlaceholder),
                                Flexible(child: Text(people, style: MarketText.sub)),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 테두리가 있는 네모 사진.
class TilePhoto extends StatelessWidget {
  const TilePhoto(this.item, {super.key, required this.size, this.iconSize = 26});

  final MarketItem item;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    position: DecorationPosition.foreground,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(MarketSize.photoRadius),
      border: Border.all(color: context.colors.strokeWeak),
    ),
    child: MarketPhoto(item, size: size, radius: MarketSize.photoRadius, iconSize: iconSize),
  );
}

/// 제목, 장소와 때, 금액. 내 거래의 카드([isCard])에서는 제목이 한 줄이고 띠가 없다.
class TileText extends StatelessWidget {
  const TileText(this.item, {super.key, this.mixed = false, this.isCard = false});

  final MarketItem item;
  final bool mixed;
  final bool isCard;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        isCard ? item.title : keepWords(item.title),
        maxLines: isCard ? 1 : 2,
        overflow: TextOverflow.ellipsis,
        style: MarketText.name,
      ),
      const SizedBox(height: AppSpace.s2),
      _where(context),
      const SizedBox(height: AppSpace.s2),
      PriceLine(item, badge: !isCard),
    ],
  );

  Widget _where(BuildContext context) {
    final deadline = item.deadline;
    final when = TextSpan(
      text: keepWords(deadline == null ? ago(item.createdAt) : untilText(deadline)),
      style: !item.closed && deadline != null && isToday(deadline) ? TextStyle(color: context.colors.fgBrand) : null,
    );
    final kind = mixed ? '${item.type.label} · ' : '';
    // 큰 글자에서는 줄이지 않고 다음 줄로 넘긴다
    if (MediaQuery.textScalerOf(context).scale(1) > 1.2) {
      return Text.rich(
        TextSpan(text: keepWords('$kind${item.place} · '), children: [when]),
        style: MarketText.sub,
      );
    }
    // 장소가 길면 장소만 줄이고 때는 남긴다
    return Row(
      children: [
        if (mixed) Text(kind, style: MarketText.sub),
        Flexible(
          child: Text(
            item.place,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textWidthBasis: TextWidthBasis.longestLine,
            style: MarketText.sub,
          ),
        ),
        Text.rich(
          TextSpan(text: ' · ', children: [when]),
          style: MarketText.sub,
        ),
      ],
    );
  }
}

/// 불러오는 동안의 한 줄. 심부름만 보는 목록이면 사진 자리가 없다.
class MarketTileSkeleton extends StatelessWidget {
  const MarketTileSkeleton({super.key, this.photo = MarketSize.photo});

  final double? photo;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: MarketSize.photoGap,
    children: [
      if (photo case final size?) Skeleton(width: size, height: size, radius: MarketSize.photoRadius),
      const Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpace.s8,
          children: [SkeletonLine(.8, height: 18), SkeletonLine(.5), SkeletonLine(.35, height: 18)],
        ),
      ),
    ],
  );
}
