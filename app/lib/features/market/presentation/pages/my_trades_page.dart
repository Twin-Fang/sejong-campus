import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_refresh_view.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/empty_view.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../router/service_shell.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../community/presentation/widgets/choice_sheet.dart';
import '../../../community/presentation/widgets/community_gate.dart';
import '../../../community/presentation/widgets/content_menu.dart' show morePath;
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../domain/entities/market_item.dart';
import '../../domain/repositories/market_repository.dart';
import '../../market_providers.dart';
import '../market_labels.dart';
import '../market_look.dart';
import '../providers/market_data_providers.dart';
import '../widgets/market_parts.dart';
import '../widgets/market_tile.dart';

const _bagPath = 'M6 8.5h12l1 11.5H5ZM9 11V7.5a3 3 0 0 1 6 0V11';

enum _Tab {
  going('진행 중', '안 쓰는 물건부터 올려 보세요', '올린 글과 지원한 학생을 여기에서 모아 봐요.'),
  done('끝난 글', '아직 끝난 글이 없어요', '거래를 마치거나 마감된 글이 여기에 모여요.'),
  joined('참여한 글', '같이 사고 부탁도 들어줘 보세요', '참여하거나 지원한 글을 여기에서 모아 봐요.');

  const _Tab(this.label, this.emptyTitle, this.emptyMessage);

  final String label;
  final String emptyTitle;
  final String emptyMessage;
}

/// 내가 올린 글과 참여한 글. 할 일이 있는 글이 위에 온다.
class MyTradesPage extends StatelessWidget {
  const MyTradesPage({super.key});

  @override
  Widget build(BuildContext context) => CommunityGate(
    failed: '장터를 불러오지 못했어요',
    frame: (body) => SafeArea(bottom: false, child: body),
    builder: (_) => const _Trades(),
  );
}

class _Trades extends ConsumerStatefulWidget {
  const _Trades();

  @override
  ConsumerState<_Trades> createState() => _TradesState();
}

class _TradesState extends ConsumerState<_Trades> {
  _Tab _tab = _Tab.going;

  /// 바꾸고 있다. 두 번 눌리지 않게 한다.
  bool _busy = false;

  Future<void> _refresh() async {
    try {
      ref
        ..invalidate(myMarketItemsProvider)
        ..invalidate(joinedMarketItemsProvider);
      await (ref.read(myMarketItemsProvider.future), ref.read(joinedMarketItemsProvider.future)).wait;
    } on ParallelWaitError catch (error) {
      final (mine, joined) = error.errors as (AsyncError?, AsyncError?);
      if (mounted) showErrorNotice(context, errorMessageOf((mine ?? joined)!.error));
    }
  }

  Future<void> _run(MarketItem item, Future<void> Function(MarketRepository repository) request, String done) async {
    if (_busy) return;
    setState(() => _busy = true);
    final sent = await attempt(context, () => request(ref.read(marketRepositoryProvider)));
    if (!mounted) return;
    setState(() => _busy = false);
    refreshMarket(ref, item.id);
    if (sent) showNotice(context, done);
  }

  Future<void> _openMenu(MarketItem item) async {
    final act = await showChoiceSheet<VoidCallback>(
      context,
      title: '무엇을 할까요?',
      choices: [
        for (final (status, label) in _changesOf(item))
          (
            value: () => _run(item, (repository) => repository.setStatus(item.id, status), '상태를 바꿨어요'),
            label: label,
            detail: null,
          ),
        (value: () => context.push('/market/${item.id}/edit'), label: '고치기', detail: null),
        (value: () => _delete(item), label: '지우기', detail: null),
      ],
    );
    if (mounted) act?.call();
  }

  Future<void> _delete(MarketItem item) async {
    final confirmed = await showConfirmDialog(
      context,
      title: '이 글을 지울까요?',
      message: item.deleteMessage,
      confirmLabel: '지우기',
    );
    if (confirmed && mounted) await _run(item, (repository) => repository.delete(item.id), '글을 지웠어요');
  }

  @override
  Widget build(BuildContext context) {
    final mineState = ref.watch(myMarketItemsProvider), joinedState = ref.watch(joinedMarketItemsProvider);
    final mine = currentOf(mineState), joined = currentOf(joinedState);
    final lists = mine == null || joined == null ? null : _sort(mine, joined);
    final failed = [mineState, joinedState].where((state) => state.hasError && !state.isLoading).firstOrNull;
    return Scaffold(
      backgroundColor: context.colors.bgBasement,
      appBar: AppBar(
        toolbarHeight: MarketSize.bar,
        backgroundColor: context.colors.bgBasement,
        scrolledUnderElevation: 0,
        automaticallyImplyLeading: false,
        titleSpacing: MarketSize.side,
        title: Semantics(header: true, child: Text('내 거래', style: MarketText.pageTitle)),
      ),
      body: AppRefreshView(
        onRefresh: _refresh,
        slivers: [
          SliverToBoxAdapter(child: _chips(lists)),
          if (lists != null)
            if (lists[_tab]!.isEmpty)
              SliverFillRemaining(hasScrollBody: false, child: _empty())
            else ...[
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: MarketSize.side),
                sliver: SliverList.separated(
                  itemCount: lists[_tab]!.length,
                  separatorBuilder: (_, _) => const SizedBox(height: AppSpace.s12),
                  itemBuilder: (_, index) => _card(lists[_tab]![index]),
                ),
              ),
              // 떠 있는 하단 메뉴에 가리지 않게 끝을 비운다
              SliverToBoxAdapter(child: SizedBox(height: AppSpace.s24 + MediaQuery.paddingOf(context).bottom)),
            ]
          else if (failed != null)
            SliverFillRemaining(
              child: Padding(
                padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
                child: MessageView.error(
                  failed.error!,
                  onRetry: () => ref
                    ..invalidate(myMarketItemsProvider)
                    ..invalidate(joinedMarketItemsProvider),
                ),
              ),
            )
          else
            SliverToBoxAdapter(
              child: Semantics(
                label: '불러오고 있어요',
                child: Column(
                  spacing: AppSpace.s12,
                  children: [
                    for (var index = 0; index < 4; index++)
                      const _CardBox(child: MarketTileSkeleton(photo: MarketSize.cardPhoto)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// 지금 할 일이 있는 글과 아직 끝나지 않은 글이 먼저다.
  Map<_Tab, List<MarketItem>> _sort(List<MarketItem> mine, List<MarketItem> joined) {
    final going = mine.where((item) => !_isDone(item));
    return {
      _Tab.going: [...going.where((item) => _taskOf(item) != null), ...going.where((item) => _taskOf(item) == null)],
      _Tab.done: mine.where(_isDone).toList(),
      _Tab.joined: [...joined.where((item) => !_isDone(item)), ...joined.where(_isDone)],
    };
  }

  Widget _chips(Map<_Tab, List<MarketItem>>? lists) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.fromLTRB(MarketSize.side, AppSpace.s14, MarketSize.side, 18),
    child: Row(
      spacing: MarketSize.chipGap,
      children: [
        for (final tab in _Tab.values)
          MarketChip(
            label: lists == null ? tab.label : '${tab.label} ${lists[tab]!.length}',
            selected: tab == _tab,
            height: MarketSize.mineChip,
            // 바탕이 회색이라 칩은 그보다 조금 짙게 둔다
            color: context.colors.strokeWeak.withValues(alpha: .05),
            onTap: () => setState(() => _tab = tab),
          ),
      ],
    ),
  );

  Widget _empty() {
    final (label, onAction) = switch (_tab) {
      _Tab.going => ('글 올리기', () => context.push('/market/write')),
      _Tab.done => (null, null),
      _Tab.joined => ('새로 올라온 글 보기', () => openServiceTab(context, '/market')),
    };
    return EmptyView(
      icon: _bagPath,
      title: _tab.emptyTitle,
      message: _tab.emptyMessage,
      actionLabel: label,
      onAction: onAction,
    );
  }

  Widget _card(MarketItem item) {
    if (_tab == _Tab.joined) {
      final (line, isHot) = _nextOf(item);
      return _TradeCard(item: item, line: line, isHot: isHot);
    }
    final task = _tab == _Tab.going ? _taskOf(item) : null;
    return _TradeCard(
      item: item,
      line: task?.line ?? item.badgeText ?? (item.type == MarketType.groupBuy ? item.gatheredText : item.openText),
      isHot: task != null,
      onMenu: _busy ? null : () => _openMenu(item),
      hasMenu: true,
      action: task == null
          ? null
          : task.picks
          ? ('맡을 학생 고르기', () => context.push('/market/${item.id}'))
          : (
              '거래 마치기',
              _busy
                  ? null
                  : () => _run(item, (repository) => repository.setStatus(item.id, SaleStatus.sold), '거래를 마쳤어요'),
            ),
    );
  }
}

/// 마감이 지난 공동구매는 물건을 나눈 뒤에 끝난다.
bool _isDone(MarketItem item) => item.isSold || (item.type != MarketType.groupBuy && item.isPast);

/// 올린 글에서 지금 내가 할 일. 없으면 null이다. picks면 지원한 학생을 고를 차례다.
({String line, bool picks})? _taskOf(MarketItem item) => switch (item.type) {
  MarketType.usedGoods => item.status == SaleStatus.reserved ? (line: '예약 중', picks: false) : null,
  MarketType.groupBuy => item.closed ? (line: '${item.badgeText} · ${item.gatheredText}', picks: false) : null,
  MarketType.errand when item.closed => (line: '맡을 학생을 정했어요', picks: false),
  MarketType.errand => item.participantCount == 0 ? null : (line: '${item.participantCount}명이 해보겠다고 했어요', picks: true),
};

/// 참여한 글에서 다음에 있을 일과, 내가 할 일인지.
(String, bool) _nextOf(MarketItem item) => switch (item) {
  _ when _isDone(item) => (item.selected ? '맡은 일을 마쳤어요' : item.badgeText!, false),
  MarketItem(type: MarketType.groupBuy) => (item.seatsLeft > 0 ? '${item.gatheredText}이 모였어요' : '모두 모였어요', false),
  MarketItem(selected: true) => ('내가 맡았어요', true),
  _ => (item.closed ? '다른 학생이 맡았어요' : '글쓴이가 고르고 있어요', false),
};

/// 메뉴에서 바꿀 수 있는 상태. 시간이 지난 글은 다시 받을 수 없다.
List<(SaleStatus, String)> _changesOf(MarketItem item) {
  final isErrand = item.type == MarketType.errand;
  if (item.type == MarketType.usedGoods) {
    return [
      for (final status in SaleStatus.values)
        if (status != item.status) (status, '${status.label}${status == SaleStatus.sold ? '로' : '으로'} 바꾸기'),
    ];
  }
  if (!item.isSold) {
    return [(SaleStatus.sold, !isErrand ? '모집 마치기' : (item.closed ? '거래 마치기' : '그만 찾기'))];
  }
  return item.isPast ? const [] : [(SaleStatus.onSale, isErrand ? '다시 찾기' : '다시 모집하기')];
}

class _CardBox extends StatelessWidget {
  const _CardBox({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Material(
    color: context.colors.bgDefault,
    borderRadius: BorderRadius.circular(MarketSize.cardRadius),
    clipBehavior: Clip.antiAlias,
    child: Padding(padding: const EdgeInsets.all(MarketSize.cardPad), child: child),
  );
}

/// 글 하나의 카드. 맨 위에 지금 상태를, 할 일이 있으면 아래에 단추를 둔다.
class _TradeCard extends StatelessWidget {
  const _TradeCard({
    required this.item,
    required this.line,
    required this.isHot,
    this.hasMenu = false,
    this.onMenu,
    this.action,
  });

  final MarketItem item;
  final String line;

  /// 내가 할 일이라 짙은 크림슨으로 보인다.
  final bool isHot;
  final bool hasMenu;
  final VoidCallback? onMenu;
  final (String, VoidCallback?)? action;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => context.push('/market/${item.id}'),
      child: _CardBox(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      text: keepWords('${item.type.label} · '),
                      children: [
                        TextSpan(
                          text: keepWords(line),
                          style: isHot ? TextStyle(color: colors.fgBrand) : null,
                        ),
                      ],
                    ),
                    style: MarketText.cardState.copyWith(color: _isDone(item) ? colors.fgMuted : null),
                  ),
                ),
                if (hasMenu) _menuButton(colors),
              ],
            ),
            const SizedBox(height: AppSpace.s10),
            Semantics(
              button: true,
              child: MergeSemantics(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: MarketSize.cardGap,
                  children: [
                    TilePhoto(item, size: MarketSize.cardPhoto),
                    Expanded(child: TileText(item, isCard: true)),
                  ],
                ),
              ),
            ),
            if (action case (final label, final onPressed)) ...[
              const SizedBox(height: AppSpace.s16),
              _button(colors, label, onPressed),
            ],
          ],
        ),
      ),
    );
  }

  // 누르는 칸은 44인데 줄 높이는 글자만큼이라, 카드의 여백 쪽으로 넘쳐 놓는다
  Widget _menuButton(AppColors colors) => Semantics(
    button: true,
    label: '${item.title} 더 보기',
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onMenu,
      child: SizedBox(
        width: MarketSize.touch,
        height: 20,
        child: OverflowBox(
          maxHeight: MarketSize.touch,
          child: Align(
            alignment: Alignment.centerRight,
            child: RotatedBox(quarterTurns: 1, child: LineIcon(morePath, size: 20, color: colors.fgMuted)),
          ),
        ),
      ),
    ),
  );

  Widget _button(AppColors colors, String label, VoidCallback? onPressed) => Semantics(
    label: '${item.title} $label',
    button: true,
    excludeSemantics: true,
    onTap: onPressed,
    child: FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(MarketSize.cardButton),
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
        textStyle: MarketText.cardState,
        backgroundColor: colors.bgNeutralWeak,
        foregroundColor: colors.fgNeutral,
        disabledBackgroundColor: colors.bgNeutralWeak,
        disabledForegroundColor: colors.fgSubtle,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(MarketSize.photoRadius)),
      ),
      child: Text(label),
    ),
  );
}
