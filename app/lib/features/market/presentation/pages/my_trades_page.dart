import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_line_tabs.dart';
import '../../../../core/widgets/empty_view.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../community/presentation/widgets/community_gate.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../domain/entities/market_item.dart';
import '../../market_providers.dart';
import '../market_labels.dart';
import '../providers/market_data_providers.dart';
import '../widgets/trade_row.dart';

const _bagPath = 'M6 8.5h12l1 11.5H5ZM9 11V7.5a3 3 0 0 1 6 0V11';
const _side = EdgeInsets.symmetric(horizontal: AppSpace.s20);

/// 내가 올린 글과 참여한 글. 내가 할 일이 있는 글이 위에 온다.
class MyTradesPage extends StatelessWidget {
  const MyTradesPage({super.key});

  @override
  Widget build(BuildContext context) => CommunityGate(failed: '장터를 불러오지 못했어요', builder: (_) => const _Trades());
}

class _Trades extends ConsumerStatefulWidget {
  const _Trades();

  @override
  ConsumerState<_Trades> createState() => _TradesState();
}

class _TradesState extends ConsumerState<_Trades> {
  bool _joined = false;

  /// 마치고 있는 글. 두 번 눌리지 않게 한다.
  String? _finishing;

  FutureProvider<List<MarketItem>> get _provider => _joined ? joinedMarketItemsProvider : myMarketItemsProvider;

  Future<void> _refresh() async {
    try {
      ref.invalidate(_provider);
      await ref.read(_provider.future);
    } catch (error) {
      if (mounted) showErrorNotice(context, errorMessageOf(error));
    }
  }

  Future<void> _finish(MarketItem item, String done) async {
    setState(() => _finishing = item.id);
    final sent = await attempt(context, () => ref.read(marketRepositoryProvider).setStatus(item.id, SaleStatus.sold));
    if (!mounted) return;
    setState(() => _finishing = null);
    refreshMarket(ref, item.id);
    if (sent) showNotice(context, done);
  }

  @override
  Widget build(BuildContext context) {
    final found = ref.watch(_provider);
    final items = currentOf(found);
    return RefreshIndicator(
      onRefresh: _refresh,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: _side,
            sliver: SliverToBoxAdapter(
              child: AppLineTabs(
                options: const [(false, '올린 글'), (true, '참여한 글')],
                selected: _joined,
                onSelect: (joined) => setState(() => _joined = joined),
              ),
            ),
          ),
          if (items != null)
            if (items.isEmpty)
              SliverFillRemaining(hasScrollBody: false, child: _empty())
            else ...[
              SliverList.list(children: _joined ? _joinedRows(items) : _myRows(items)),
              // 떠 있는 하단 메뉴에 가리지 않게 끝을 비운다
              SliverToBoxAdapter(child: SizedBox(height: AppSpace.s24 + MediaQuery.paddingOf(context).bottom)),
            ]
          else if (found.hasError && !found.isLoading)
            SliverFillRemaining(
              child: Padding(
                padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
                child: MessageView.error(found.error!, onRetry: () => ref.invalidate(_provider)),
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
                      for (var index = 0; index < 5; index++) const SkeletonRow(leading: 56, lines: [.3, .7, .5]),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _empty() => _joined
      ? const EmptyView(icon: _bagPath, title: '같이 사거나 먹을 글을 찾아보세요', message: '참여하거나 지원한 글을 여기에서 모아 봐요.')
      : EmptyView(
          icon: _bagPath,
          title: '안 쓰는 물건부터 올려 보세요',
          message: '올린 글과 지원한 학생을 여기에서 모아 봐요.',
          actionLabel: '글 올리기',
          onAction: () => context.push('/market/write'),
        );

  List<Widget> _myRows(List<MarketItem> items) {
    final todo = <Widget>[], waiting = <Widget>[], over = <Widget>[];
    for (final item in items) {
      final row = _myRow(item);
      (row.done ? over : (row.actionLabel != null ? todo : waiting)).add(row);
    }
    return [
      if (todo.isNotEmpty) ..._section('지금 할 일이 있어요', todo),
      if (todo.isNotEmpty && (waiting.isNotEmpty || over.isNotEmpty)) const SectionGap(),
      if (waiting.isNotEmpty) ..._section('기다리고 있어요', waiting),
      if (over.isNotEmpty) ..._section('끝난 글', over),
    ];
  }

  List<Widget> _section(String title, List<Widget> rows) => [
    Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s20, AppSpace.s20, 0),
      child: Semantics(header: true, child: Text(title, style: Theme.of(context).textTheme.titleLarge)),
    ),
    _lines(rows),
  ];

  Widget _lines(List<Widget> rows) => Padding(
    padding: _side,
    child: Column(
      children: [
        for (final (index, row) in rows.indexed) ...[if (index > 0) const Divider(), row],
      ],
    ),
  );

  /// 올린 글 하나의 다음 할 일. 버튼이 붙으면 내가 할 일이 있는 글이다.
  TradeRow _myRow(MarketItem item) {
    TradeRow finish(String status, String label, String done) => TradeRow(
      item: item,
      status: status,
      urgent: true,
      actionLabel: label,
      onAction: _finishing == null ? () => _finish(item, done) : null,
    );
    TradeRow over(String status) => TradeRow(item: item, status: status, done: true);
    TradeRow waiting(String status) => TradeRow(item: item, status: status);

    final deadline = item.deadline;
    return switch (item.type) {
      MarketType.usedGoods => switch (item.status) {
        SaleStatus.sold => over('거래를 마쳤어요'),
        SaleStatus.reserved => finish('예약 중 · ${item.place}에서 만나요', '거래 마치기', '거래를 마쳤어요'),
        SaleStatus.onSale => waiting('판매 중 · ${item.place}'),
      },
      MarketType.groupBuy when item.isSold => over('거래를 마쳤어요'),
      MarketType.groupBuy when item.closed => finish(
        '${item.isPast && item.seatsLeft > 0 ? '마감됐어요 · ${item.gatheredText}' : '모두 모였어요'} · ${item.place}에서 나눠요',
        '거래 마치기',
        '거래를 마쳤어요',
      ),
      MarketType.groupBuy => waiting('${item.gatheredText} · ${untilText(deadline!)}'),
      MarketType.meal when item.isPast => over('${whenText(deadline!)} 약속이 지났어요'),
      MarketType.meal when item.isSold => over('모집을 마쳤어요 · ${whenText(deadline!)}'),
      MarketType.meal => waiting('${seatsLeftText(item.seatsLeft)} · ${whenText(deadline!)}'),
      MarketType.errand when item.isSold => over('끝났어요'),
      MarketType.errand when item.isPast => over('마감됐어요'),
      MarketType.errand when item.isAssigned => finish('맡겼어요 · ${untilText(deadline!)}', '거래 마치기', '거래를 마쳤어요'),
      MarketType.errand when item.participantCount > 0 => TradeRow(
        item: item,
        status: '${item.participantCount}명이 해보겠다고 했어요',
        urgent: true,
        actionLabel: '고르기',
        onAction: () => context.push('/market/${item.id}'),
      ),
      MarketType.errand => waiting('첫 지원을 기다려요 · ${untilText(deadline!)}'),
    };
  }

  List<Widget> _joinedRows(List<MarketItem> items) {
    final rows = [for (final item in items) _joinedRow(item)];
    // 끝난 글은 아래로 모은다
    return [
      _lines([...rows.where((row) => !row.done), ...rows.where((row) => row.done)]),
    ];
  }

  TradeRow _joinedRow(MarketItem item) {
    final deadline = item.deadline!;
    final (status, urgent, done) = switch (item.type) {
      MarketType.meal when item.isPast => ('${whenText(deadline)} 약속이 지났어요', false, true),
      MarketType.meal => ('${whenText(deadline)}, ${item.place}에서 만나요', isToday(deadline), false),
      MarketType.errand when item.isSold => (item.selected ? '끝났어요' : '모집을 마쳤어요', false, true),
      MarketType.errand when item.selected => ('내가 맡았어요 · ${untilText(deadline)}', true, false),
      MarketType.errand when item.closed => (item.isPast ? '마감됐어요' : '다른 학생이 맡았어요', false, true),
      MarketType.errand => ('글쓴이가 고르고 있어요', false, false),
      _ when item.isSold => ('거래를 마쳤어요', false, true),
      _ when item.isPast => ('마감됐어요 · ${item.gatheredText}', false, false),
      _ when item.closed => ('모두 모였어요 · ${item.place}에서 나눠요', false, false),
      _ => ('${item.gatheredText}이 모였어요', false, false),
    };
    return TradeRow(item: item, status: status, urgent: urgent, done: done);
  }
}
