import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/widgets/app_refresh_view.dart';
import '../../../../core/widgets/empty_view.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../router/service_shell.dart';
import '../../../community/presentation/widgets/community_gate.dart';
import '../../../community/presentation/widgets/load_more_button.dart';
import '../../../community/presentation/widgets/similar_posts.dart';
import '../../domain/entities/market_item.dart';
import '../market_labels.dart';
import '../market_look.dart';
import '../providers/market_data_providers.dart';
import '../widgets/market_header.dart';
import '../widgets/market_tile.dart';
import '../widgets/write_menu.dart';

const _searchPath = 'M10.5 4a6.5 6.5 0 1 0 0 13a6.5 6.5 0 1 0 0-13M15.5 15.5 20 20';
const _side = EdgeInsets.symmetric(horizontal: MarketSize.side);

// 이만큼은 움직여야 방향이 바뀐 것으로 본다. 맨 위에서는 머리줄이 늘 보인다
const _moved = 6.0;
const _headArea = 68.0;

/// 글쓰기 단추가 동그랗게 줄기 시작하는 자리.
const _writeShrinks = 4.0;

/// 장터의 홈. 여러 종류가 섞인 목록 하나이고, 종류를 고르면 그 종류만 보인다.
class MarketHomePage extends StatelessWidget {
  const MarketHomePage({super.key});

  // 장터 글은 커뮤니티 글이라 커뮤니티 이용에 동의해야 볼 수 있다
  @override
  Widget build(BuildContext context) => CommunityGate(
    failed: '장터를 불러오지 못했어요',
    frame: (body) => SafeArea(bottom: false, child: body),
    builder: (_) => const _Home(),
  );
}

class _Home extends ConsumerStatefulWidget {
  const _Home();

  @override
  ConsumerState<_Home> createState() => _HomeState();
}

class _HomeState extends ConsumerState<_Home> {
  final _input = TextEditingController();
  final _focus = FocusNode();
  final _isHeadHidden = ValueNotifier(false);
  final _isScrolled = ValueNotifier(false);
  double _lastOffset = 0;

  /// 마지막으로 읽은 주소. 글 보기에서 분류를 누르면 종류와 분류가 적혀 온다.
  Uri? _asked;

  /// null이면 전체다.
  MarketType? _type;
  ItemCategory? _category;
  String _query = '';
  bool _isFinding = false;

  // 보던 목록이 뒤에 남아 있으면 새로 만들지 않고 주소만 바뀐다
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final uri = GoRouterState.of(context).uri, before = _asked;
    if (uri == before) return;
    _asked = uri;
    _type = marketTypeOf(uri.queryParameters['type']);
    _category = ItemCategory.values.where((each) => each.code == uri.queryParameters['category']).firstOrNull;
    if (before == null) return;
    _query = '';
    _isFinding = false;
    _input.clear();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      openServiceTab(context, '/market');
      _show(() {});
    });
  }

  @override
  void dispose() {
    _input.dispose();
    _focus.dispose();
    _isHeadHidden.dispose();
    _isScrolled.dispose();
    super.dispose();
  }

  MarketFilter get _filter => (type: _type, category: _type == MarketType.usedGoods ? _category : null, query: _query);

  /// 찾는 말이 없으면 null이다.
  AsyncValue<List<MarketItem>>? _watchSimilar() =>
      _query.isEmpty ? null : ref.watch(similarMarketItemsProvider(_filter));

  Future<void> _refresh() async {
    try {
      ref
        ..invalidate(similarMarketItemsProvider)
        ..invalidate(marketListProvider(_filter));
      await ref.read(marketListProvider(_filter).future);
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
        (ref.watch(marketListProvider(_filter)).value?.items.isEmpty ?? false);
  }

  /// 목록이 바뀌면 처음부터 보인다.
  void _show(VoidCallback change) {
    setState(change);
    final scroll = PrimaryScrollController.of(context);
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  void _search(String text) => _show(() => _query = text.trim());

  void _find() {
    setState(() => _isFinding = true);
    WidgetsBinding.instance.addPostFrameCallback((_) => _focus.requestFocus());
  }

  void _clear() {
    _input.clear();
    if (_query.isNotEmpty) _search('');
  }

  void _endFind() {
    _focus.unfocus();
    _isFinding = false;
    _input.clear();
    _query.isEmpty ? setState(() {}) : _search('');
  }

  bool _onScroll(ScrollNotification scroll) {
    final ScrollMetrics(:pixels, :outOfRange, :axis) = scroll.metrics;
    if (axis != Axis.vertical || scroll is! ScrollUpdateNotification) return false;
    _isScrolled.value = pixels > _writeShrinks;
    if (pixels <= _headArea) {
      _isHeadHidden.value = false;
      _lastOffset = pixels;
    } else if (!outOfRange && (pixels - _lastOffset).abs() >= _moved) {
      // 끝에서 튕겨 돌아오는 것은 올린 것이 아니다
      _isHeadHidden.value = pixels > _lastOffset;
      _lastOffset = pixels;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          NotificationListener<ScrollNotification>(
            onNotification: _onScroll,
            child: AppRefreshView(
              onRefresh: _refresh,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              header: MarketHeader(
                isHidden: _isHeadHidden,
                type: _type,
                category: _category,
                onType: (type) => _show(() {
                  _type = type;
                  _category = null;
                }),
                onCategory: (category) => _show(() => _category = category),
                onFind: _find,
                field: _isFinding
                    ? MarketSearchField(
                        controller: _input,
                        focus: _focus,
                        onSearch: _search,
                        onClear: _clear,
                        onClose: _endFind,
                      )
                    : null,
              ),
              slivers: _results(),
            ),
          ),
          // 찾는 글이 없을 때는 가운데 버튼 하나만 두고, 찾는 말을 적는 동안에는 가리지 않는다
          if (!_foundNothing)
            Positioned(
              right: MarketSize.writeSide,
              bottom: MediaQuery.paddingOf(context).bottom,
              child: ListenableBuilder(
                listenable: Listenable.merge([_isScrolled, _focus]),
                builder: (_, _) => _focus.hasFocus ? const SizedBox.shrink() : WriteButton(isSmall: _isScrolled.value),
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _results() {
    final state = ref.watch(marketListProvider(_filter));
    // 로그인이 바뀐 직후에는 앞 학생의 목록을 보이지 않는다
    final list = state.hasValue && !state.isReloading ? state.requireValue : null;
    final similar = _watchSimilar(), close = similar?.found ?? const <MarketItem>[];
    if (list == null || (list.items.isEmpty && (similar?.waiting ?? false))) {
      return [
        if (state.hasError && !state.hasValue && !state.isLoading)
          SliverFillRemaining(
            child: Padding(
              padding: EdgeInsets.only(bottom: _endSpace),
              child: MessageView.error(state.error!, onRetry: () => ref.invalidate(marketListProvider)),
            ),
          )
        else
          SliverToBoxAdapter(
            child: Semantics(
              label: '불러오고 있어요',
              child: Column(
                children: [
                  for (var index = 0; index < 5; index++)
                    Padding(
                      padding: const EdgeInsets.all(MarketSize.side),
                      child: MarketTileSkeleton(photo: _type == MarketType.errand ? null : MarketSize.photo),
                    ),
                ],
              ),
            ),
          ),
      ];
    }
    if (list.items.isEmpty && close.isEmpty) return [SliverFillRemaining(hasScrollBody: false, child: _empty())];
    return [
      _rows(list.items),
      if (list.items.length < list.total)
        SliverToBoxAdapter(
          child: LoadMoreButton(label: '글 더 보기', onLoad: ref.read(marketListProvider(_filter).notifier).loadMore),
        ),
      if (close.isNotEmpty) ...[
        SliverPadding(
          padding: _side,
          sliver: SliverToBoxAdapter(
            child: SimilarTitle(count: close.length, alone: list.items.isEmpty),
          ),
        ),
        _rows(close),
      ],
      SliverToBoxAdapter(child: SizedBox(height: _endSpace)),
    ];
  }

  double get _endSpace => MarketSize.writeSpace + MediaQuery.paddingOf(context).bottom;

  Widget _rows(List<MarketItem> items) => SliverList.separated(
    itemCount: items.length,
    separatorBuilder: (_, _) => const Divider(indent: MarketSize.side, endIndent: MarketSize.side),
    itemBuilder: (_, index) => MarketTile(items[index], mixed: _type == null),
  );

  Widget _empty() => _query.isNotEmpty
      ? EmptyView(
          icon: _searchPath,
          title: '맞는 글을 찾지 못했어요',
          message: '다른 낱말로 찾거나 새로 올라온 글을 둘러보세요.',
          actionLabel: '새로 올라온 글 보기',
          onAction: () {
            _type = null;
            _endFind();
          },
        )
      : Padding(
          padding: const EdgeInsets.only(bottom: AppSpace.s40),
          child: EmptyView(
            icon: (_type ?? MarketType.usedGoods).icon,
            title: '첫 글을 올려 보세요',
            message: '새 글이 올라오면 여기에 보여요.',
          ),
        );
}
