import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/search_text.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/app_line_tabs.dart';
import '../../../../core/widgets/app_refresh_view.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/write_scaffold.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../me/presentation/widgets/detail_layout.dart' show currentOf;
import '../../domain/entities/shop.dart';
import '../providers/place_book.dart';
import '../providers/shop_data_providers.dart';
import '../shop_labels.dart';
import '../widgets/shop_find.dart' show ShopSearchField;
import '../widgets/shop_lists.dart';
import '../widgets/shop_parts.dart';
import '../widgets/shop_rows.dart';

const _maxQuery = 60;

/// 이름으로 찾은 것. [onlySaved]면 카카오맵이 답하지 않아 추천할 때 친 말로만 찾았다.
typedef _Search = ({String query, List<String> placeIds, bool onlySaved});

const _Search _noSearch = (query: '', placeIds: [], onlySaved: false);

/// 학교 주변의 추천 맛집과 추천받는 중인 가게. 제휴 매장은 켜야 보인다.
class NearbyPage extends ConsumerStatefulWidget {
  const NearbyPage({super.key, this.showsRequests = false, this.showsDeals = false, this.query = ''});

  final bool showsRequests;
  final bool showsDeals;
  final String query;

  @override
  ConsumerState<NearbyPage> createState() => _NearbyPageState();
}

class _NearbyPageState extends ConsumerState<NearbyPage> {
  late final _input = TextEditingController(text: widget.query);
  late bool _showsRequests = widget.showsRequests;
  late bool _showsDeals = widget.showsDeals && !widget.showsRequests;
  bool _showsBarDeals = false;
  ShopKind? _kind;
  String? _areaId;

  /// 찾는 동안은 null이다.
  _Search? _search = _noSearch;

  /// 지금 찾거나 찾은 말. 늦게 온 답이 다음에 찾은 것을 덮지 않게 한다.
  String _query = '';

  bool get _isFiltered => _kind != null || _areaId != null;
  ShopFilter get _filter =>
      (areaId: _areaId, kind: _kind, query: _search?.query ?? '', placeIds: _search?.placeIds ?? _noSearch.placeIds);

  @override
  void initState() {
    super.initState();
    if (widget.query.trim() case final query when query.isNotEmpty) {
      _find(query.length > _maxQuery ? query.substring(0, _maxQuery) : query);
    }
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _find(String query) async {
    // 답을 받지 못했던 말은 다시 눌러 찾을 수 있다
    if (query == _query && !(_search?.onlySaved ?? false)) return;
    _query = query;
    _search = query.isEmpty ? _noSearch : null;
    if (_isBuilt) setState(() {});
    if (query.isEmpty) return;
    _Search found;
    try {
      found = (query: query, placeIds: await ref.read(placeBookProvider.notifier).findIds(query), onlySaved: false);
    } on Exception {
      found = (query: query, placeIds: const [], onlySaved: true);
    }
    if (mounted && _query == query) setState(() => _search = found);
  }

  // 첫 화면을 그리기 전에는 setState를 부를 수 없다
  bool _isBuilt = false;

  bool get _isConsented => currentOf(ref.read(meProvider))?.communityConsented ?? false;

  Future<void> _refresh() async {
    final book = ref.read(placeBookProvider.notifier);
    if (_search?.onlySaved ?? false) await _find(_query);
    if (!mounted) return;
    try {
      if (_showsDeals) {
        final deals = await ref.refresh(shopDealsProvider.future);
        await book.bring([for (final deal in deals.take(liveBatch)) ?deal.shop], again: true);
      } else if (!_showsRequests) {
        final page = await ref.refresh(shopsProvider(_filter).future);
        await book.bring(page.items, again: true);
      } else if (_isConsented) {
        ref.invalidate(myEndedRequestsProvider);
        final page = await ref.refresh(shopRequestsProvider(_filter).future);
        await book.bring([for (final request in page.items) request.shop], again: true);
      }
    } catch (error) {
      // 보던 목록은 그대로 두고 실패만 알린다
      if (mounted) showErrorNotice(context, errorMessageOf(error));
    }
  }

  void _write([String? query]) =>
      context.push(Uri(path: '$nearbyPath/new', queryParameters: query == null ? null : {'q': query}).toString());

  @override
  Widget build(BuildContext context) {
    _isBuilt = true;
    final areas = ref.watch(shopAreasProvider).value ?? const <ShopArea>[];
    return BackScaffold(
      title: '학교 주변',
      actions: [
        IconButton(
          tooltip: '저장한 가게',
          onPressed: () => context.push('$nearbyPath/saved'),
          icon: const LineIcon(bookmarkPath),
        ),
        const SizedBox(width: AppSpace.s8),
      ],
      body: WriteScaffold(
        label: '추천하기',
        onWrite: _write,
        body: AppRefreshView(
          onRefresh: _refresh,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverList.list(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s12),
                  child: ShopSearchField(
                    controller: _input,
                    hint: '찾는 가게를 적어 보세요',
                    onFind: _find,
                    onChanged: (text) {
                      if (text.isEmpty) _find('');
                    },
                  ),
                ),
                Padding(
                  padding: shopSide,
                  child: AppLineTabs(
                    options: const [(false, '추천 맛집'), (true, '추천받는 중')],
                    selected: _showsRequests,
                    onSelect: (requests) => setState(() {
                      _showsRequests = requests;
                      if (requests) _showsDeals = false;
                    }),
                  ),
                ),
                _chips(areas),
                if (_search?.onlySaved ?? false)
                  const Padding(
                    padding: EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s8),
                    child: ShopHint('카카오맵이 답하지 않아 가게를 추천할 때 친 말로만 찾았어요.', live: true),
                  ),
              ],
            ),
            if (_search == null)
              pendingShops(null, '', () {})
            else if (_showsDeals)
              ..._deals()
            else ...[
              ..._showsRequests ? _requests() : _shops(),
              if (_kind == null)
                SliverToBoxAdapter(child: BarsRow('술집은 따로 볼 수 있어요', onTap: () => setState(() => _kind = ShopKind.bar))),
            ],
            const SliverToBoxAdapter(child: SizedBox(height: writeButtonSpace)),
          ],
        ),
      ),
    );
  }

  Widget _chips(List<ShopArea> areas) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s12),
    child: Row(
      spacing: AppSpace.s8,
      children: [
        if (!_showsRequests)
          AppChip(label: '제휴 매장 보기', selected: _showsDeals, onTap: () => setState(() => _showsDeals = !_showsDeals)),
        for (final kind in ShopKind.values)
          AppChip(
            label: kind.label,
            selected: kind == _kind,
            onTap: () => setState(() => _kind = kind == _kind ? null : kind),
          ),
        for (final area in areas)
          AppChip(
            label: area.name,
            selected: area.id == _areaId,
            onTap: () => setState(() => _areaId = area.id == _areaId ? null : area.id),
          ),
      ],
    ),
  );

  List<Widget> _shops() {
    final provider = shopsProvider(_filter), async = ref.watch(provider), page = currentOf(async);
    if (page == null) return [pendingShops(async, '가게를 불러오지 못했어요.', () => ref.invalidate(provider))];
    return pagedShops(
      ref,
      page: page,
      shopOf: (shop) => shop,
      row: ShopRow.new,
      onMore: ref.read(provider.notifier).loadMore,
      showsCount: true,
      empty: _empty('처음으로 추천해 보세요', '가 본 가게를 추천하면 다른 학생의 추천을 받아 여기에 등록해요.'),
    );
  }

  List<Widget> _requests() {
    final me = currentOf(ref.watch(meProvider));
    if (me != null && !me.communityConsented) return [_consent()];
    final provider = shopRequestsProvider(_filter);
    final async = me == null ? ref.watch(meProvider) : ref.watch(provider);
    final page = me == null ? null : currentOf(ref.watch(provider));
    if (page == null) {
      return [
        pendingShops(async, '가게를 불러오지 못했어요.', () => me == null ? ref.invalidate(meProvider) : ref.invalidate(provider)),
      ];
    }
    final ended = _query.isEmpty
        ? currentOf(ref.watch(myEndedRequestsProvider)) ?? const <ShopRequest>[]
        : const <ShopRequest>[];
    return [
      const SliverToBoxAdapter(
        child: Padding(padding: shopSide, child: ShopHint('24시간 안에 다른 학생의 추천을 정한 수만큼 받으면 추천 맛집으로 등록해요.')),
      ),
      ...pagedShops(
        ref,
        page: page,
        shopOf: (request) => request.shop,
        row: RequestRow.new,
        onMore: ref.read(provider.notifier).loadMore,
        empty: _empty('추천을 기다리는 가게가 없어요', '좋아하는 가게를 추천하면 여기에서 다른 학생의 추천을 받아요.'),
      ),
      if (ended.isNotEmpty) ...[
        const SliverToBoxAdapter(child: ShopGroupTitle('등록하지 못한 내 추천')),
        ...pagedShops(
          ref,
          page: (items: ended, total: ended.length, nextPage: 1, hasNext: false),
          shopOf: (request) => request.shop,
          row: RequestRow.new,
          onMore: () async {},
          empty: const SizedBox.shrink(),
        ),
      ],
    ];
  }

  Widget _consent() => SliverToBoxAdapter(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ShopHint('커뮤니티 이용 규칙에 동의하면 다른 학생이 추천한 가게를 볼 수 있어요.'),
          AppLinkButton(label: '규칙 보러 가기', arrow: true, onPressed: _write),
        ],
      ),
    ),
  );

  List<Widget> _deals() {
    final async = ref.watch(shopDealsProvider), deals = currentOf(async);
    if (deals == null) return [pendingShops(async, '제휴를 불러오지 못했어요.', () => ref.invalidate(shopDealsProvider))];
    final (:areaId, :kind, :query, :placeIds) = _filter;
    final matches = searchMatcher(query);
    final found = [
      for (final deal in deals)
        if ((areaId == null || deal.shop?.areaId == areaId) &&
            (kind == null || deal.shop?.kind == kind) &&
            (matches([deal.name]) || placeIds.contains(deal.shop?.placeId)))
          deal,
    ];
    if (query.isNotEmpty && found.isEmpty) return [SliverToBoxAdapter(child: _notFound())];
    return dealSlivers(
      ref,
      deals: found,
      empty: deals.isEmpty ? '학생회가 매장과 맺은 제휴를 올리면 여기에서 볼 수 있어요.' : '맞는 매장을 찾지 못했어요. 구역이나 종류를 바꿔 보세요.',
      showsBars: _showsBarDeals || kind == ShopKind.bar,
      onShowBars: () => setState(() => _showsBarDeals = true),
    );
  }

  /// 처음에는 거의 비어 있어, 비었을 때 추천하는 길을 보인다.
  Widget _empty(String title, String text) {
    if (_query.isNotEmpty) return _notFound();
    if (_isFiltered) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s28),
        child: ShopHint('조건에 맞는 가게가 없어요. 고른 것을 줄이면 더 볼 수 있어요.'),
      );
    }
    return ShopEmpty(title: title, text: text, action: '가게 추천하기', onAction: _write);
  }

  /// 찾는 가게가 없으면 친 말 그대로 추천하러 간다.
  Widget _notFound() => ShopEmpty(
    icon: searchPath,
    title: '“$_query” 가게는 아직 없어요',
    text: '${_isFiltered ? '고른 것을 줄이면 더 볼 수 있어요. ' : ''}가 본 가게라면 카카오맵에서 찾아 추천해 보세요.',
    action: '이 가게 추천하기',
    onAction: () => _write(_query),
  );
}
