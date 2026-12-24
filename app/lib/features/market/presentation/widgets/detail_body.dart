import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/links/open_link.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/state_label.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../domain/entities/market_item.dart';
import '../market_labels.dart';
import 'meal_seats.dart';
import 'people_count.dart';
import 'photo_strip.dart';

const _side = EdgeInsets.symmetric(horizontal: AppSpace.s20);
const _nextPath = 'M9 6l6 6-6 6';
const _clockPath = 'M12 4a8 8 0 1 0 0 16a8 8 0 1 0 0-16M12 7.5V12l3 2';
const _pinPath =
    'M12 20.5s-6.5-5.600-6.500-10.500a6.500 6.500 0 0 1 13 0c0 4.900-6.500 10.500-6.500 10.500ZM12 8a2 2 0 1 0 0 4a2 2 0 1 0 0-4';

/// 종류마다 다른 상세의 내용. 아래 버튼은 화면이 놓는다.
class DetailBody extends StatelessWidget {
  const DetailBody({super.key, required this.detail});

  final MarketDetail detail;

  MarketItem get _item => detail.item;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: switch (_item.type) {
      MarketType.usedGoods => _usedGoods(context),
      MarketType.groupBuy => _groupBuy(context),
      MarketType.meal => _meal(context),
      MarketType.errand => _errand(context),
    },
  );

  List<Widget> _usedGoods(BuildContext context) => [
    if (detail.images.isNotEmpty) ...[
      PhotoStrip(title: _item.title, images: detail.images),
      const SizedBox(height: AppSpace.s16),
    ],
    Padding(
      padding: _side,
      child: DetailHeading(item: _item, price: _item.priceText),
    ),
    _Facts([
      ('분류', _text(context, [?_item.category?.label, _item.brandNew ? '새 제품' : '쓰던 물건'].join(' · '))),
      if (_item.course.isNotEmpty) ('과목', _text(context, _item.course)),
      (_item.type.placeLabel, _text(context, _item.place)),
      ('판매자', _author(context)),
    ]),
    ..._content(context),
  ];

  List<Widget> _groupBuy(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final deadline = _item.deadline!, left = _item.seatsLeft;
    return [
      Padding(
        padding: _side,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpace.s16,
          children: [
            Expanded(
              child: DetailHeading(item: _item, priceLabel: '1명에', price: _item.priceText),
            ),
            if (detail.images.firstOrNull case final image?)
              ZoomPhoto(url: image.url, label: '${_item.title} 사진 1', size: 96),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s20, AppSpace.s20, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.s10,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpace.s8,
              children: [
                Text('${_item.gatheredText}이 모였어요', style: textTheme.titleLarge),
                if (!_item.isOver) Text(left > 0 ? '$left명 더 모이면 주문해요' : '모두 모였어요', style: textTheme.bodyMedium),
              ],
            ),
            PeopleBar(count: _item.participantCount, capacity: _item.capacity!, height: AppSpace.s12),
          ],
        ),
      ),
      _Facts([
        ('마감', _deadline(context, deadline)),
        (_item.type.placeLabel, _text(context, _item.place)),
        if (_item.linkUrl case final url?) ('상품', _ProductLink(url)),
        ('올린 학생', _author(context)),
      ]),
      ..._content(context),
      if (detail.images.length > 1) ...[
        const SizedBox(height: AppSpace.s16),
        PhotoStrip(title: _item.title, images: detail.images),
      ],
    ];
  }

  List<Widget> _meal(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final at = _item.deadline!;
    return [
      Padding(
        padding: _side,
        child: DetailHeading(item: _item),
      ),
      const SizedBox(height: AppSpace.s16),
      Container(
        color: context.colors.bgBrandWeak,
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s16),
        child: Column(
          spacing: AppSpace.s10,
          children: [
            for (final (icon, text, style) in [
              (_clockPath, whenText(at), textTheme.headlineMedium),
              (_pinPath, _item.place, textTheme.bodyLarge),
            ])
              Row(
                spacing: AppSpace.s12,
                children: [
                  LineIcon(icon, color: context.colors.fgBrand),
                  Expanded(child: Text(keepWords(text), style: style)),
                ],
              ),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s24, AppSpace.s20, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.s14,
          children: [
            Text(
              _item.closed ? '${_item.participantCount}명이 모였어요' : seatsLeftText(_item.seatsLeft),
              style: textTheme.titleLarge,
            ),
            MealSeats(detail: detail),
          ],
        ),
      ),
      ..._content(context),
      DetailTip(
        _item.closed
            ? '먹은 만큼 각자 내요.'
            : '먹은 만큼 각자 내요. ${clockText(at)}${seoulTime(at).minute == 0 ? '가' : '이'} 지나면 모집을 마쳐요.',
      ),
    ];
  }

  List<Widget> _errand(BuildContext context) => [
    Padding(
      padding: _side,
      child: DetailHeading(item: _item, priceLabel: '사례금', price: _item.priceText),
    ),
    _Facts([
      ('언제까지', _deadline(context, _item.deadline!)),
      (_item.type.placeLabel, _text(context, _item.place)),
      ('지원', _text(context, _item.participantCount == 0 ? '첫 지원을 기다려요' : '${_item.participantCount}명이 해보겠다고 했어요')),
      ('올린 학생', _author(context)),
    ]),
    ..._content(context),
    if (!detail.mine && !_item.closed) const DetailTip('글쓴이가 나를 고르면 1:1 채팅이 열려요. 사례금은 일을 마친 뒤 직접 받아요.'),
  ];

  List<Widget> _content(BuildContext context) => [
    if (detail.content.isNotEmpty)
      Padding(
        padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s16, AppSpace.s20, 0),
        child: Text(
          keepWords(detail.content),
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: AppFont.regular),
        ),
      ),
  ];

  Widget _text(BuildContext context, String text) =>
      Text(keepWords(text), style: Theme.of(context).textTheme.bodyLarge);

  Widget _deadline(BuildContext context, DateTime at) => Text(
    keepWords('${whenText(at)}까지'),
    style: Theme.of(context).textTheme.bodyLarge
        ?.copyWith(color: isToday(at) && !_item.isOver ? context.colors.fgBrand : null),
  );

  Widget _author(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _text(context, _item.author),
      Text(agoWith(_item.createdAt, '올렸어요'), style: Theme.of(context).textTheme.bodyMedium),
    ],
  );
}

/// 상태, 제목, 금액.
class DetailHeading extends StatelessWidget {
  const DetailHeading({super.key, required this.item, this.price, this.priceLabel});

  final MarketItem item;
  final String? price;

  /// 금액 앞의 작은 글: "1명에", "사례금".
  final String? priceLabel;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StateLabel(item.stateText, active: item.isActive),
        Semantics(header: true, child: Text(keepWords(item.title), style: textTheme.headlineSmall)),
        if (price case final price?)
          Text.rich(
            TextSpan(
              text: priceLabel == null ? null : '$priceLabel ',
              style: textTheme.bodyLarge?.copyWith(color: context.colors.fgMuted),
              children: [TextSpan(text: keepWords(price), style: textTheme.headlineMedium)],
            ),
          ),
      ],
    );
  }
}

/// 이름과 값이 있는 줄들. 위아래와 사이에 얇은 선이 있다.
class _Facts extends StatelessWidget {
  const _Facts(this.facts);

  final List<(String, Widget)> facts;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s16, AppSpace.s20, 0),
    child: Column(
      children: [
        for (final (name, value) in facts) ...[
          const Divider(),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpace.s12,
              children: [
                SizedBox(
                  width: MediaQuery.textScalerOf(context).scale(72),
                  child: Text(name, style: Theme.of(context).textTheme.bodyMedium),
                ),
                Expanded(child: value),
              ],
            ),
          ),
        ],
        const Divider(),
      ],
    ),
  );
}

class _ProductLink extends StatelessWidget {
  const _ProductLink(this.url);

  final String url;

  Future<void> _open(BuildContext context) async {
    if (await openWebLink(url) || !context.mounted) return;
    showErrorNotice(context, '지금은 열지 못했어요. 잠시 뒤 다시 시도해 주세요.');
  }

  @override
  Widget build(BuildContext context) => Semantics(
    link: true,
    child: InkWell(
      onTap: () => _open(context),
      child: Row(
        spacing: AppSpace.s2,
        children: [
          Flexible(child: Text('판매 페이지 보기', style: Theme.of(context).textTheme.bodyLarge)),
          LineIcon(_nextPath, size: 18, color: context.colors.fgSubtle),
        ],
      ),
    ),
  );
}

/// 옅은 바탕에 적는 안내.
class DetailTip extends StatelessWidget {
  const DetailTip(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s16, AppSpace.s20, 0),
    child: DecoratedBox(
      decoration: BoxDecoration(color: context.colors.bgNeutralWeak, borderRadius: BorderRadius.circular(AppRadius.r3)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s14),
        child: Text(keepWords(text), style: Theme.of(context).textTheme.bodyMedium),
      ),
    ),
  );
}
