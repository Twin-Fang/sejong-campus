import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_scroll_tabs.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/empty_view.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/write_scaffold.dart';
import '../../../community/presentation/widgets/community_gate.dart';
import '../../../community/presentation/widgets/load_more_button.dart';
import '../../../feed/presentation/feed_labels.dart' show personPath;
import '../../../friend/presentation/friend_labels.dart' show peoplePath;
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../../notice/presentation/widgets/loadable.dart';
import '../../domain/entities/gathering.dart';
import '../gather_labels.dart';
import '../providers/gather_data_providers.dart';
import '../widgets/gather_fields.dart' show nextPath, showPlaceSheet;
import '../widgets/gather_rows.dart';

const _searchPath = 'M10.5 4a6.5 6.5 0 1 0 0 13a6.5 6.5 0 1 0 0-13M15.5 15.5 20 20';
const _closePath = 'M7 7l10 10M17 7L7 17';
const _pinPath =
    'M12 20.5s-6.5-5.6-6.5-10.5a6.5 6.5 0 0 1 13 0c0 4.9-6.5 10.5-6.5 10.5ZM12 8a2 2 0 1 0 0 4a2 2 0 1 0 0-4';
const _anywhere = '모든 곳';
const _side = EdgeInsets.symmetric(horizontal: AppSpace.s20);

/// 같이 하기의 목록. 종류를 고르지 않으면 곧 만나는 글과 새 글을 나눠 보인다. [type]은 처음 고를 종류다.
class GatherPage extends StatelessWidget {
  const GatherPage({super.key, this.type});

  final GatherType? type;

  @override
  Widget build(BuildContext context) => CommunityGate(
    failed: '같이 하기를 불러오지 못했어요',
    frame: (body) => BackScaffold(title: '같이 하기', body: body),
    builder: (_) => _Gather(type: type),
  );
}

class _Gather extends ConsumerStatefulWidget {
  const _Gather({required this.type});

  final GatherType? type;

  @override
  ConsumerState<_Gather> createState() => _GatherState();
}

class _GatherState extends ConsumerState<_Gather> {
  final _input = TextEditingController();
  late GatherType? _type = widget.type;
  bool _isSearching = false;
  String _query = '';

  /// 택시로 가는 곳. 고르지 않았으면 빈 글이다.
  String _destination = '';

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  bool get _isTaxi => _type == GatherType.taxi && _query.isEmpty;

  List<GatherFilter> get _filters => [
    if (_type == null && _query.isEmpty)
      for (final shelf in const [GatherShelf.soon, GatherShelf.fresh]) (shelf: shelf, type: null, query: '')
    else
      (shelf: GatherShelf.all, type: _type, query: _query),
  ];

  Future<void> _refresh() async {
    try {
      if (_isTaxi && _destination.isNotEmpty) {
        ref.invalidate(taxisProvider(_destination));
        await ref.read(taxisProvider(_destination).future);
        return;
      }
      await Future.wait([for (final filter in _filters) ref.refresh(gatherListProvider(filter).future)]);
    } catch (error) {
      // 보던 목록은 그대로 두고 실패만 알린다
      if (mounted) showErrorNotice(context, errorMessageOf(error));
    }
  }

  void _select(GatherType? type) => setState(() {
    _type = type;
    _destination = '';
  });

  void _toggleSearch() => setState(() {
    _isSearching = !_isSearching;
    _input.clear();
    _query = '';
  });

  void _search(String text) => setState(() {
    _query = text.trim();
    _destination = '';
  });

  Future<void> _pickDestination(List<TaxiPlace> places) async {
    final picked = await showPlaceSheet(
      context,
      title: '어디로 가요?',
      places: [
        _anywhere,
        for (final place in places)
          if (!place.isCampus) place.name,
      ],
      selected: _destination.isEmpty ? _anywhere : _destination,
    );
    if (picked != null && mounted) setState(() => _destination = picked == _anywhere ? '' : picked);
  }

  @override
  Widget build(BuildContext context) => BackScaffold(
    title: '같이 하기',
    actions: [
      IconButton(
        tooltip: _isSearching ? '검색 닫기' : '검색',
        onPressed: _toggleSearch,
        icon: LineIcon(_isSearching ? _closePath : _searchPath),
      ),
      Padding(
        padding: const EdgeInsets.only(right: AppSpace.s8),
        child: IconButton(
          tooltip: '내 활동',
          onPressed: () => context.push('/community/activity?tab=gather'),
          icon: const LineIcon(personPath),
        ),
      ),
    ],
    body: WriteScaffold(
      label: '글 올리기',
      onWrite: () => context.push('$gatherPath/write${_type == null ? '' : '?type=${_type!.code}'}'),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_isSearching)
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s4, AppSpace.s20, AppSpace.s8),
              child: AppTextField(
                hint: '제목, 만나는 곳, 과목으로 찾아보세요',
                controller: _input,
                autofocus: true,
                maxLength: 100,
                textInputAction: TextInputAction.search,
                onSubmitted: _search,
              ),
            ),
          AppScrollTabs<GatherType?>(
            options: [(null, '전체'), for (final type in GatherType.values) (type, type.label)],
            selected: _type,
            onSelect: _select,
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                // 다른 종류를 고르면 처음부터 보인다
                key: ValueKey((_type, _query, _destination)),
                physics: const AlwaysScrollableScrollPhysics(),
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                // 글 올리기 버튼이 마지막 글을 가리지 않게 비운다
                padding: const EdgeInsets.only(bottom: writeButtonSpace),
                children: [
                  if (_isTaxi) _destinationPart(),
                  if (_isTaxi && _destination.isNotEmpty)
                    _TaxisTo(_destination)
                  else
                    for (final (index, filter) in _filters.indexed) ...[
                      if (index > 0) const SectionGap(),
                      _Shelf(filter: filter, onReset: _toggleSearch),
                    ],
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _destinationPart() => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s20, AppSpace.s20, 0),
    child: Loadable(
      value: ref.watch(taxiPlacesProvider),
      onRetry: () => ref.invalidate(taxiPlacesProvider),
      errorText: '가는 곳을 불러오지 못했어요',
      builder: (places) => _DestinationButton(destination: _destination, onTap: () => _pickDestination(places)),
    ),
  );
}

/// 택시로 가는 곳을 고르는 줄.
class _DestinationButton extends StatelessWidget {
  const _DestinationButton({required this.destination, required this.onTap});

  final String destination;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: Material(
      color: context.colors.bgNeutralWeak,
      borderRadius: BorderRadius.circular(AppRadius.r3),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s16),
          child: Row(
            spacing: AppSpace.s12,
            children: [
              const LineIcon(_pinPath, size: 22),
              Expanded(
                child: Text(
                  keepWords(destination.isEmpty ? '어디로 가요?' : '가는 곳 · $destination'),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              LineIcon(nextPath, size: 20, color: context.colors.fgSubtle),
            ],
          ),
        ),
      ),
    ),
  );
}

/// 제목이 있는 묶음 하나.
class _Part extends StatelessWidget {
  const _Part({required this.children, this.title});

  final String? title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: _side.copyWith(top: title == null ? 0 : AppSpace.s24, bottom: AppSpace.s8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title case final title?)
          Semantics(header: true, child: Text(keepWords(title), style: Theme.of(context).textTheme.headlineSmall)),
        ...children,
      ],
    ),
  );
}

/// 가는 곳을 골랐을 때. 같은 곳을 먼저, 가까운 곳을 그다음에 보인다.
class _TaxisTo extends ConsumerWidget {
  const _TaxisTo(this.destination);

  final String destination;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Loadable(
    value: ref.watch(taxisProvider(destination)),
    onRetry: () => ref.invalidate(taxisProvider(destination)),
    errorText: '택시를 불러오지 못했어요',
    loading: const Padding(padding: _side, child: GatherRowsSkeleton()),
    builder: (taxis) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Part(
          title: '같은 곳으로 가요',
          children: [
            if (taxis.same.isEmpty) _NoRows('$destination에 가는 택시를 먼저 올려 보세요.'),
            for (final (index, item) in taxis.same.indexed) ...[if (index > 0) const Divider(), TaxiRow(item)],
          ],
        ),
        if (taxis.nearby.isNotEmpty) ...[
          const SectionGap(),
          _Part(
            title: '가까운 곳으로 가요',
            children: [
              for (final (index, (:item, :meters)) in taxis.nearby.indexed) ...[
                if (index > 0) const Divider(),
                TaxiRow(item, showsPlace: true, distance: '$destination에서 약 ${(meters / 1000).toStringAsFixed(1)}km'),
              ],
            ],
          ),
        ],
      ],
    ),
  );
}

/// 조건에 맞는 글과 "글 더 보기". 택시는 도착마다 묶는다.
class _Shelf extends ConsumerWidget {
  const _Shelf({required this.filter, required this.onReset});

  final GatherFilter filter;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = gatherListProvider(filter);
    return Loadable(
      value: ref.watch(provider),
      onRetry: () => ref.invalidate(provider),
      errorText: '글을 불러오지 못했어요',
      loading: const Padding(padding: _side, child: GatherRowsSkeleton()),
      builder: (found) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ..._parts(context, found.items),
          if (found.items.length < found.total)
            LoadMoreButton(label: '글 더 보기', onLoad: ref.read(provider.notifier).loadMore),
        ],
      ),
    );
  }

  List<Widget> _parts(BuildContext context, List<Gathering> items) {
    final title = switch (filter.shelf) {
      GatherShelf.soon => '곧 만나요',
      GatherShelf.fresh => '새로 올라왔어요',
      GatherShelf.all => null,
    };
    if (title != null) {
      return [
        _Part(
          title: title,
          children: [
            items.isNotEmpty
                ? GatherRows(items)
                : _NoRows(filter.shelf == GatherShelf.soon ? '오늘 같이 먹거나 탈 사람을 모아 보세요.' : '프로젝트나 스터디를 같이할 사람을 모아 보세요.'),
          ],
        ),
      ];
    }
    if (items.isEmpty) return [_empty(context)];
    if (filter.type != GatherType.taxi) {
      return [
        _Part(children: [GatherRows(items)]),
      ];
    }
    // 서버가 떠나는 시각 순서로 준다
    final places = {for (final item in items) item.destination!};
    return [
      for (final (index, place) in places.indexed) ...[
        if (index > 0) const SectionGap(),
        _Part(
          title: place,
          children: [
            for (final (row, item) in items.where((item) => item.destination == place).indexed) ...[
              if (row > 0) const Divider(),
              TaxiRow(item),
            ],
          ],
        ),
      ],
    ];
  }

  Widget _empty(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpace.s40),
    child: filter.query.isEmpty
        ? EmptyView(
            icon: filter.type?.icon ?? peoplePath,
            title: filter.type?.firstText ?? '같이 하고 싶은 일을 올려 보세요',
            message: '글을 올리면 같이할 사람이 여기에서 찾아올 수 있어요.',
          )
        : EmptyView(
            icon: _searchPath,
            title: '맞는 글을 찾지 못했어요',
            message: '다른 낱말로 찾거나 새로 올라온 글을 둘러보세요.',
            actionLabel: '모두 보기',
            onAction: onReset,
          ),
  );
}

/// 묶음에 글이 없을 때의 한 줄.
class _NoRows extends StatelessWidget {
  const _NoRows(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpace.s16),
    child: Text(keepWords(text), style: Theme.of(context).textTheme.bodyMedium),
  );
}
