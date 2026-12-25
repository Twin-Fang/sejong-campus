import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/app_line_tabs.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/empty_view.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/write_scaffold.dart';
import '../../../community/presentation/widgets/community_gate.dart';
import '../../../community/presentation/widgets/load_more_button.dart';
import '../../../community/presentation/widgets/similar_posts.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../domain/entities/market_item.dart';
import '../market_labels.dart';
import '../providers/market_data_providers.dart';
import '../widgets/item_rows.dart';
import '../widgets/trade_row.dart';

const _searchPath = 'M10.5 4a6.5 6.5 0 1 0 0 13a6.5 6.5 0 1 0 0-13M15.5 15.5 20 20';
const _closePath = 'M7 7l10 10M17 7L7 17';
const _nextPath = 'M9 6l6 6-6 6';
const _side = EdgeInsets.symmetric(horizontal: AppSpace.s20);

/// 장터의 홈. 전체에서는 종류마다 몇 개씩 모아 보이고, 종류를 고르면 그 목록이 이어진다.
class MarketHomePage extends StatelessWidget {
  const MarketHomePage({super.key});

  // 장터 글은 커뮤니티 글이라 커뮤니티 이용에 동의해야 볼 수 있다
  @override
  Widget build(BuildContext context) => CommunityGate(failed: '장터를 불러오지 못했어요', builder: (_) => const _Home());
}

class _Home extends ConsumerStatefulWidget {
  const _Home();

  @override
  ConsumerState<_Home> createState() => _HomeState();
}

class _HomeState extends ConsumerState<_Home> {
  final _input = TextEditingController();

  /// null이면 전체다.
  MarketType? _type;
  ItemCategory? _category;
  String _query = '';

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  MarketFilter _filterOf(MarketType type) =>
      (type: type, category: type == MarketType.usedGoods && _type == type ? _category : null, query: _query);

  List<MarketFilter> get _filters => [
    for (final type in _type == null ? MarketType.values : [_type!]) _filterOf(type),
  ];

  /// 찾는 말이 없으면 null이다.
  AsyncValue<List<MarketItem>>? _watchSimilar() => _query.isEmpty
      ? null
      : ref.watch(
          similarMarketItemsProvider((
            type: _type,
            category: _type == MarketType.usedGoods ? _category : null,
            query: _query,
          )),
        );

  Future<void> _refresh() async {
    try {
      ref.invalidate(similarMarketItemsProvider);
      final filters = _filters;
      for (final filter in filters) {
        ref.invalidate(marketListProvider(filter));
      }
      await Future.wait([for (final filter in filters) ref.read(marketListProvider(filter).future)]);
    } catch (error) {
      // 보던 목록은 그대로 두고 실패만 알린다
      if (mounted) showErrorNotice(context, errorMessageOf(error));
    }
  }

  bool get _foundNothing {
    final similar = _watchSimilar();
    return similar != null &&
        !similar.waiting &&
        similar.found.isEmpty &&
        _filters.every((filter) => ref.watch(marketListProvider(filter)).value?.items.isEmpty ?? false);
  }

  void _select(MarketType? type) => setState(() => _type = type);

  // 홈의 아래쪽에서 눌러도 고른 목록의 처음부터 보인다
  void _openType(MarketType type) {
    _select(type);
    PrimaryScrollController.of(context).jumpTo(0);
  }

  void _search(String text) => setState(() => _query = text.trim());

  void _clear() {
    _input.clear();
    _search('');
  }

  @override
  Widget build(BuildContext context) {
    return WriteScaffold(
      label: '글 올리기',
      // 찾는 글이 없을 때는 가운데 버튼 하나만 둔다
      onWrite: _foundNothing ? null : () => context.push('/market/write'),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverToBoxAdapter(child: _header()),
            ..._results(),
          ],
        ),
      ),
    );
  }

  Widget _header() => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s4, AppSpace.s20, 0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListenableBuilder(
          listenable: _input,
          builder: (context, _) => AppTextField(
            hint: '물건, 메뉴, 할 일로 찾아보세요',
            controller: _input,
            textInputAction: TextInputAction.search,
            prefixIcon: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: LineIcon(
                _searchPath,
                size: 22,
                color: _input.text.isEmpty ? context.colors.fgSubtle : context.colors.fgNeutral,
              ),
            ),
            suffixIcon: _input.text.isEmpty
                ? null
                : IconButton(
                    tooltip: '검색어 지우기',
                    onPressed: _clear,
                    icon: LineIcon(_closePath, size: 20, color: context.colors.fgSubtle),
                  ),
            onSubmitted: _search,
          ),
        ),
        const SizedBox(height: AppSpace.s12),
        AppLineTabs<MarketType?>(
          options: [(null, '전체'), for (final type in MarketType.values) (type, type.label)],
          selected: _type,
          onSelect: _select,
        ),
      ],
    ),
  );

  List<Widget> _results() {
    final states = [for (final filter in _filters) ref.watch(marketListProvider(filter))];
    // 로그인이 바뀐 직후에는 앞 학생의 목록을 보이지 않는다
    final lists = [
      for (final state in states)
        if (state.hasValue && !state.isReloading) state.requireValue,
    ];
    final chips = _type == MarketType.usedGoods ? SliverToBoxAdapter(child: _categories()) : null;
    final similar = _watchSimilar(), close = similar?.found ?? const <MarketItem>[];
    final total = lists.fold(0, (sum, list) => sum + list.items.length);
    if (lists.length < states.length || (total == 0 && (similar?.waiting ?? false))) {
      final failed = states.where((state) => state.hasError && !state.hasValue && !state.isLoading).firstOrNull;
      return [
        ?chips,
        if (failed != null)
          SliverFillRemaining(
            child: Padding(
              padding: EdgeInsets.only(bottom: writeButtonSpace + MediaQuery.paddingOf(context).bottom),
              child: MessageView.error(failed.error!, onRetry: () => ref.invalidate(marketListProvider)),
            ),
          )
        else
          SliverPadding(
            padding: _side,
            sliver: SliverToBoxAdapter(
              child: Semantics(
                label: '불러오고 있어요',
                child: Column(
                  children: [
                    for (var index = 0; index < 6; index++) const SkeletonRow(leading: 72, lines: [.6, .4, .8]),
                  ],
                ),
              ),
            ),
          ),
      ];
    }
    if (total == 0 && close.isEmpty) return [?chips, SliverFillRemaining(hasScrollBody: false, child: _empty())];
    return [
      ?chips,
      if (_type == null)
        SliverToBoxAdapter(
          child: _digest({for (final (index, type) in MarketType.values.indexed) type: lists[index].items}),
        )
      else ...[
        ..._list(_type!, lists.single.items),
        if (lists.single.items.length < lists.single.total)
          SliverToBoxAdapter(
            child: LoadMoreButton(
              label: '글 더 보기',
              onLoad: ref.read(marketListProvider(_filterOf(_type!)).notifier).loadMore,
            ),
          ),
      ],
      if (close.isNotEmpty) ...[
        SliverPadding(
          padding: _side,
          sliver: SliverToBoxAdapter(
            child: SimilarTitle(count: close.length, alone: total == 0),
          ),
        ),
        if (_type == null)
          SliverPadding(
            padding: _side,
            sliver: SliverList.separated(
              itemCount: close.length,
              separatorBuilder: (_, _) => const Divider(),
              itemBuilder: (_, index) => TradeRow(item: close[index], status: _summaryOf(close[index])),
            ),
          )
        else
          ..._list(_type!, close),
      ],
      // 글 올리기 버튼이 마지막 글을 가리지 않게 비운다
      SliverToBoxAdapter(child: SizedBox(height: writeButtonSpace + MediaQuery.paddingOf(context).bottom)),
    ];
  }

  /// 여러 종류가 섞인 줄에 보일 금액이나 시각.
  String _summaryOf(MarketItem item) => switch (item.type) {
    MarketType.usedGoods => item.priceText,
    MarketType.groupBuy => '1명에 ${item.priceText}',
    MarketType.meal => '${dayText(item.deadline!)} ${clockText(item.deadline!)}',
    MarketType.errand => '사례금 ${item.priceText}',
  };

  Widget _empty() => _query.isNotEmpty
      ? EmptyView(
          icon: _searchPath,
          title: '맞는 글을 찾지 못했어요',
          message: '다른 낱말로 찾거나 새로 올라온 글을 둘러보세요.',
          actionLabel: '새로 올라온 글 보기',
          onAction: () {
            _select(null);
            _clear();
          },
        )
      : EmptyView(icon: (_type ?? MarketType.usedGoods).icon, title: '첫 글을 올려 보세요', message: '새 글이 올라오면 여기에 보여요.');

  Widget _categories() => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s16, AppSpace.s20, 0),
    child: Row(
      spacing: AppSpace.s8,
      children: [
        for (final category in [null, ...ItemCategory.values])
          AppChip(
            label: category?.label ?? '전체',
            selected: _category == category,
            onTap: () => setState(() => _category = category),
          ),
      ],
    ),
  );

  /// 종류마다 몇 개씩. 글이 없는 종류는 빼고, 덩어리 사이를 굵은 선으로 나눈다.
  Widget _digest(Map<MarketType, List<MarketItem>> found) {
    final meals = _byTime(found[MarketType.meal]!);
    final today = meals.where((item) => isToday(item.deadline!)).toList();
    final sections = [
      (MarketType.usedGoods, '새로 올라온 물건', found[MarketType.usedGoods]!.take(8)),
      today.isEmpty || _query.isNotEmpty
          ? (MarketType.meal, '같이 먹어요', meals.take(3))
          : (MarketType.meal, '오늘 같이 먹어요', today.take(3)),
      (MarketType.groupBuy, '같이 사면 싸요', found[MarketType.groupBuy]!.take(2)),
      (MarketType.errand, '도움이 필요해요', found[MarketType.errand]!.take(3)),
    ].where((section) => section.$3.isNotEmpty);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, (type, title, items)) in sections.indexed) ...[
          if (index > 0) const SectionGap(),
          _SectionTitle(title: title, onTap: () => _openType(type)),
          if (type == MarketType.usedGoods)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: _side,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpace.s12,
                children: [for (final item in items) SaleRailCard(item)],
              ),
            )
          else
            Padding(
              padding: _side,
              child: Column(children: _divided(items, showDay: today.isEmpty || _query.isNotEmpty)),
            ),
          const SizedBox(height: AppSpace.s20),
        ],
      ],
    );
  }

  List<Widget> _list(MarketType type, List<MarketItem> items) => switch (type) {
    MarketType.usedGoods => [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s20, AppSpace.s20, 0),
        sliver: SliverList.separated(
          itemCount: (items.length + 1) ~/ 2,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpace.s24),
          itemBuilder: (_, row) => Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpace.s12,
            children: [
              for (final index in [row * 2, row * 2 + 1])
                Expanded(child: index < items.length ? MarketRow(items[index]) : const SizedBox()),
            ],
          ),
        ),
      ),
    ],
    MarketType.meal => [
      SliverPadding(
        padding: _side,
        sliver: SliverList.list(children: _divided(_byTime(items), showDay: true)),
      ),
    ],
    _ => [
      SliverPadding(
        padding: _side,
        sliver: SliverList.separated(
          itemCount: items.length,
          separatorBuilder: (_, _) => const Divider(),
          itemBuilder: (_, index) => MarketRow(items[index]),
        ),
      ),
    ],
  };

  /// 사이에 얇은 선을 둔 줄들. [showDay]면 같이 먹기를 날마다 나눠 "오늘", "내일"을 적는다.
  List<Widget> _divided(Iterable<MarketItem> items, {required bool showDay}) {
    final rows = <Widget>[];
    String? day;
    for (final item in items) {
      final itemDay = showDay && item.type == MarketType.meal ? dayText(item.deadline!) : null;
      if (itemDay != day) {
        day = itemDay;
        rows.add(
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(top: AppSpace.s16),
              child: Semantics(header: true, child: Text(itemDay!, style: Theme.of(context).textTheme.titleLarge)),
            ),
          ),
        );
      } else if (rows.isNotEmpty) {
        rows.add(const Divider());
      }
      rows.add(MarketRow(item));
    }
    return rows;
  }

  List<MarketItem> _byTime(List<MarketItem> meals) => [...meals]..sort((a, b) => a.deadline!.compareTo(b.deadline!));
}

/// 덩어리의 제목. 누르면 그 종류의 목록이 열린다.
class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.onTap});

  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    button: true,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s20, AppSpace.s20, AppSpace.s12),
        child: Row(
          children: [
            Expanded(child: Text(title, style: Theme.of(context).textTheme.titleLarge)),
            LineIcon(_nextPath, size: 20, color: context.colors.fgSubtle),
          ],
        ),
      ),
    ),
  );
}
