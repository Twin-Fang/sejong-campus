import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/links/open_link.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../auth/presentation/widgets/avatar_image.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../domain/entities/market_item.dart';
import '../market_labels.dart';
import '../market_look.dart';
import '../providers/market_data_providers.dart';
import 'detail_body.dart';
import 'market_parts.dart';
import 'people_count.dart';

const _nextPath = 'M9 6l6 6-6 6';
const _downPath = 'm6 9 6 6 6-6';

/// 글쓴이, 제목, 금액, 본문의 차례로 보이는 글의 내용. 사진과 아래 단추는 화면이 놓는다.
class MarketDetailBody extends ConsumerWidget {
  const MarketDetailBody({super.key, required this.detail, this.onStatus, this.applicants, this.note});

  final MarketDetail detail;

  /// 내 중고거래의 상태를 바꾼다. 바꾸는 중이면 null이다.
  final VoidCallback? onStatus;

  /// 내 심부름에 지원한 학생들.
  final Widget? applicants;

  /// 글 끝의 안내.
  final String? note;

  MarketItem get _item => detail.item;
  bool get _hasStatus => detail.mine && _item.type == MarketType.usedGoods;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Padding(
    padding: const EdgeInsets.fromLTRB(MarketSize.side, 0, MarketSize.side, AppSpace.s24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _author(),
        const Divider(),
        if (_hasStatus) ...[
          const SizedBox(height: AppSpace.s24),
          Align(alignment: Alignment.centerLeft, child: _status(context)),
          const SizedBox(height: AppSpace.s12),
        ] else
          const SizedBox(height: AppSpace.s24),
        Semantics(header: true, child: Text(keepWords(_item.title), style: MarketText.title)),
        const SizedBox(height: AppSpace.s8),
        PriceLine(_item, badge: !_hasStatus, large: true),
        _meta(context),
        if (_item.type == MarketType.groupBuy) ...[_gathered(), const SizedBox(height: AppSpace.s4)],
        if (detail.content.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s12),
          Text(keepWords(detail.content), style: MarketText.content),
        ],
        _tally(ref.watchLikes(_item).count),
        DetailFacts(_facts(context), padding: const EdgeInsets.only(top: AppSpace.s20)),
        if (applicants case final applicants?) ...[const SizedBox(height: AppSpace.s28), applicants],
        if (note case final note?) ...[
          const SizedBox(height: AppSpace.s20),
          Text(keepWords(note), style: MarketText.note),
        ],
      ],
    ),
  );

  /// "채팅 2 · 관심 3". 0인 것은 적지 않는다.
  Widget _tally(int likes) {
    final text = [if (_item.chatCount > 0) '채팅 ${_item.chatCount}', if (likes > 0) '관심 $likes'].join(' · ');
    return text.isEmpty
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(top: AppSpace.s24),
            child: Text(text, style: MarketText.meta),
          );
  }

  /// "25학번 이야기학과 서**"에서 이름을 위에, 나머지를 아래에 적는다.
  Widget _author() {
    final cut = _item.author.lastIndexOf(' ') + 1;
    final from = _item.author.substring(0, cut).trim();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s16),
      child: MergeSemantics(
        child: Row(
          spacing: AppSpace.s10,
          children: [
            AvatarImage(detail.authorAvatar, size: MarketSize.avatar),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_item.author.substring(cut), style: MarketText.author),
                  if (from.isNotEmpty) Text(from, style: MarketText.sub),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _status(BuildContext context) => Semantics(
    button: true,
    label: '거래 상태: ${_item.status.label}. 누르면 바꿔요',
    excludeSemantics: true,
    onTap: onStatus,
    child: GestureDetector(
      onTap: onStatus,
      child: Container(
        constraints: const BoxConstraints(minHeight: MarketSize.status),
        padding: const EdgeInsets.fromLTRB(15, AppSpace.s8, AppSpace.s12, AppSpace.s8),
        decoration: BoxDecoration(
          border: Border.all(color: context.colors.strokeWeak),
          borderRadius: BorderRadius.circular(MarketSize.fieldRadius),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpace.s6,
          children: [
            Text(_item.status.label, style: MarketText.status),
            const LineIcon(_downPath, size: 18),
          ],
        ),
      ),
    ),
  );

  /// 분류(누르면 그 목록), 새 제품인지, 올린 때.
  Widget _meta(BuildContext context) {
    final isUsed = _item.type == MarketType.usedGoods, category = _item.category;
    final link = isUsed ? category?.label : _item.type.label;
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (link != null)
          Semantics(
            link: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => context.go('/market?type=${_item.type.code}${isUsed ? '&category=${category!.code}' : ''}'),
              // 글자는 작아도 누르는 칸은 넉넉하게 둔다
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
                child: Text(
                  link,
                  style: MarketText.meta.copyWith(
                    decoration: TextDecoration.underline,
                    decorationColor: context.colors.fgSubtle,
                  ),
                ),
              ),
            ),
          ),
        Text(
          [if (link != null) '', if (isUsed) _item.brandNew ? '새 제품' : '쓰던 물건', ago(_item.createdAt)].join(' · '),
          style: MarketText.meta,
        ),
      ],
    );
  }

  Widget _gathered() {
    final left = _item.seatsLeft;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s10,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpace.s8,
          children: [
            Text('${_item.gatheredText}이 모였어요', style: MarketText.price),
            Text(_item.badgeText ?? '$left명 더 모이면 주문해요', style: MarketText.meta),
          ],
        ),
        PeopleBar(count: _item.participantCount, capacity: _item.capacity!, height: AppSpace.s10),
      ],
    );
  }

  List<(String, Widget)> _facts(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyLarge;
    final isErrand = _item.type == MarketType.errand;
    Widget text(String text, [Color? color]) => Text(keepWords(text), style: style?.copyWith(color: color));
    return [
      if (_item.course.isNotEmpty) ('과목', text(_item.course)),
      if (_item.deadline case final at?)
        (
          isErrand ? '언제까지' : '마감',
          text('${whenText(at)}까지', isToday(at) && !_item.closed ? context.colors.fgBrand : null),
        ),
      (_item.type.placeLabel, text(_item.place)),
      if (_item.linkUrl case final url?) ('상품', _ProductLink(url)),
      if (isErrand && !detail.mine)
        ('지원', text(_item.participantCount == 0 ? '첫 번째로 지원해 보세요' : '${_item.participantCount}명이 해보겠다고 했어요')),
    ];
  }
}

class _ProductLink extends StatelessWidget {
  const _ProductLink(this.url);

  final String url;

  @override
  Widget build(BuildContext context) => Semantics(
    link: true,
    child: InkWell(
      onTap: () => openLink(context, url),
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
