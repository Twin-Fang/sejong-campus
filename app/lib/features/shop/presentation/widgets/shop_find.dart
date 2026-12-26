import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../community/presentation/widgets/load_more_button.dart';
import '../../domain/entities/place.dart';
import '../../domain/entities/shop.dart';
import '../../shop_providers.dart';
import '../providers/place_book.dart';
import '../shop_labels.dart';
import 'shop_parts.dart';

typedef _Found = ({String query, List<Place> places, List<KnownShop> known, int page, bool hasNext});

/// 카카오맵에서 가게를 찾는 칸과 "찾기". 검색 수를 아끼려고 적는 동안 저절로 찾지 않는다.
class ShopSearchField extends StatelessWidget {
  const ShopSearchField({
    super.key,
    required this.controller,
    required this.hint,
    required this.onFind,
    this.onChanged,
    this.autofocus = false,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String>? onFind;
  final ValueChanged<String>? onChanged;
  final bool autofocus;

  void _find() {
    final query = controller.text.trim();
    if (query.isEmpty || onFind == null) return;
    FocusManager.instance.primaryFocus?.unfocus();
    onFind!(query);
  }

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.end,
    spacing: AppSpace.s8,
    children: [
      Expanded(
        child: AppTextField(
          label: '가게 이름',
          hint: hint,
          controller: controller,
          maxLength: 60,
          autofocus: autofocus,
          textInputAction: TextInputAction.search,
          onChanged: onChanged,
          onSubmitted: (_) => _find(),
        ),
      ),
      ListenableBuilder(
        listenable: controller,
        builder: (_, _) => AppButton(
          label: '찾기',
          neutral: true,
          compact: true,
          onPressed: onFind == null || controller.text.trim().isEmpty ? null : _find,
        ),
      ),
    ],
  );
}

/// 카카오맵에서 가게를 찾아 고른다. 친 말 그대로가 저장되므로, 이름을 저절로 채워 넣지 않는다.
class ShopFind extends ConsumerStatefulWidget {
  const ShopFind({super.key, required this.hint, required this.onPick, this.start = '', this.onOther});

  final String hint;

  /// 목록에서 찾던 말. 있으면 열자마자 찾는다.
  final String start;
  final void Function(PlaceKey key, KnownShop? known) onPick;

  /// 학교 주변 매장이 아닌 제휴를 적을 수 있는 곳에서만 준다.
  final VoidCallback? onOther;

  @override
  ConsumerState<ShopFind> createState() => _ShopFindState();
}

class _ShopFindState extends ConsumerState<ShopFind> {
  late final _text = TextEditingController(text: widget.start);
  _Found? _found;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.start.isNotEmpty) _find(widget.start, isFirst: true);
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<_Found> _load(String query, int page, _Found? before) async {
    final (:places, :hasNext) = await ref.read(placeBookProvider.notifier).search(query, page);
    final known = places.isEmpty
        ? const <KnownShop>[]
        : await ref.read(shopRepositoryProvider).getKnown([for (final place in places) place.placeId]);
    return (
      query: query,
      places: [...?before?.places, ...places],
      known: [...?before?.known, ...known],
      page: page,
      hasNext: hasNext,
    );
  }

  Future<void> _find(String query, {bool isFirst = false}) async {
    _busy = true;
    _error = null;
    _found = null;
    // 열자마자 찾을 때는 아직 그리기 전이다
    if (!isFirst) setState(() {});
    _Found? found;
    String? error;
    try {
      found = await _load(query, 1, null);
    } catch (it) {
      error = errorMessageOf(it);
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _found = found;
      _error = error;
    });
  }

  Future<void> _more() async {
    final now = _found!, found = await _load(now.query, now.page + 1, now);
    if (mounted && _found == now) setState(() => _found = found);
  }

  String get _status {
    if (_error case final error?) return '가게를 찾지 못했어요. $error';
    if (_busy) return '찾고 있어요';
    return switch (_found) {
      null => widget.hint,
      final found when found.places.isEmpty => '학교에서 3km 안에 있는 “${found.query}” 가게를 찾지 못했어요. 다른 말로 찾아 보세요.',
      final found => '카카오맵에서 ${found.places.length}곳을 찾았어요. 가게를 골라 주세요.',
    };
  }

  @override
  Widget build(BuildContext context) {
    final found = _found;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(header: true, child: Text(keepWords('어느 가게예요?'), style: Theme.of(context).textTheme.headlineMedium)),
        const SizedBox(height: AppSpace.s20),
        ShopSearchField(
          controller: _text,
          hint: '예: 후문 떡볶이',
          autofocus: widget.start.isEmpty,
          onFind: _busy ? null : _find,
        ),
        const SizedBox(height: AppSpace.s10),
        ShopHint(_status, live: true),
        const SizedBox(height: AppSpace.s12),
        if (_busy)
          for (var index = 0; index < 3; index++) const SkeletonRow(lines: [.5, .7]),
        for (final place in found?.places ?? const <Place>[]) ...[_placeRow(place, found!), const Divider()],
        if (widget.onOther case final onOther?)
          _FindRow(icon: ticketPath, title: '학교 주변 매장이 아니에요', about: '공연, 어학처럼 위치 없이 올려요', onTap: onOther),
        if (found != null && found.hasNext) LoadMoreButton(label: '가게 더 보기', onLoad: _more),
      ],
    );
  }

  Widget _placeRow(Place place, _Found found) {
    final known = found.known.where((it) => it.placeId == place.placeId).firstOrNull;
    return _FindRow(
      icon: known?.kind.icon ?? pinPath,
      title: place.name,
      about: place.address,
      state: known == null
          ? null
          : known.requestId != null
          ? '추천받는 중이에요'
          : known.isListed
          ? '등록한 가게예요'
          : '제휴하는 매장이에요',
      onTap: () => widget.onPick((placeId: place.placeId, query: found.query), known),
    );
  }
}

class _FindRow extends StatelessWidget {
  const _FindRow({required this.icon, required this.title, required this.about, required this.onTap, this.state});

  final String icon;
  final String title;
  final String about;
  final String? state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpace.s10),
              child: Row(
                spacing: AppSpace.s14,
                children: [
                  LineIcon(icon),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: textTheme.bodyLarge?.copyWith(fontWeight: AppFont.bold)),
                        Text(keepWords(about), style: textTheme.bodyMedium),
                        if (state case final state?)
                          Text(
                            state,
                            style: textTheme.bodyMedium?.copyWith(
                              color: context.colors.fgBrand,
                              fontWeight: AppFont.bold,
                            ),
                          ),
                      ],
                    ),
                  ),
                  LineIcon(nextPath, size: 20, color: context.colors.fgSubtle),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 고른 가게의 이름. 카카오맵에서 다시 불러와 화면에만 보인다. [builder]의 두 번째 값이 참이면 받는 중이다.
class PickedPlace extends ConsumerStatefulWidget {
  const PickedPlace(this.placeKey, {super.key, required this.builder});

  final PlaceKey placeKey;
  final Widget Function(BuildContext context, Place? place, bool isLoading) builder;

  @override
  ConsumerState<PickedPlace> createState() => _PickedPlaceState();
}

class _PickedPlaceState extends ConsumerState<PickedPlace> {
  late Future<Place?> _place = _find();

  Future<Place?> _find() => ref.read(placeBookProvider.notifier).find(widget.placeKey);

  @override
  void didUpdateWidget(PickedPlace old) {
    super.didUpdateWidget(old);
    if (old.placeKey != widget.placeKey) _place = _find();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    // 찾지 못한 것과 답을 받지 못한 것 모두 검색어를 보인다
    future: _place,
    builder: (context, found) => widget.builder(context, found.data, found.connectionState != ConnectionState.done),
  );
}

/// 고른 가게의 이름과 주소가 있는 상자.
class PickedPlaceBox extends StatelessWidget {
  const PickedPlaceBox(this.placeKey, {super.key, this.onRepick});

  final PlaceKey placeKey;

  /// 가게를 바꿀 수 있을 때만 준다.
  final VoidCallback? onRepick;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s12),
      decoration: BoxDecoration(color: context.colors.bgNeutralWeak, borderRadius: BorderRadius.circular(AppRadius.r4)),
      child: Row(
        spacing: AppSpace.s12,
        children: [
          Expanded(
            child: PickedPlace(
              placeKey,
              builder: (context, place, isLoading) => MergeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpace.s2,
                  children: isLoading
                      ? const [Skeleton(width: 120, height: 18), Skeleton(width: 180, height: 14)]
                      : [
                          Text(
                            place?.name ?? placeKey.query,
                            style: textTheme.bodyLarge?.copyWith(fontWeight: AppFont.bold),
                          ),
                          Text(keepWords(place?.address ?? '카카오맵에서 찾지 못해 검색어를 보여 드려요'), style: textTheme.bodyMedium),
                        ],
                ),
              ),
            ),
          ),
          if (onRepick != null)
            TextButton(
              onPressed: onRepick,
              style: TextButton.styleFrom(
                foregroundColor: context.colors.fgNeutral,
                backgroundColor: context.colors.bgDefault,
                minimumSize: const Size(64, 44),
              ),
              child: const Text('바꾸기'),
            ),
        ],
      ),
    );
  }
}
