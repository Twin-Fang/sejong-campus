import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/links/open_link.dart' show openInvited;
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../auth/domain/entities/me.dart';
import '../../../auth/presentation/keeps_draft.dart';
import '../../../community/domain/entities/post.dart' show AuthorDisplay;
import '../../../community/presentation/community_labels.dart';
import '../../../community/presentation/widgets/community_gate.dart';
import '../../../community/presentation/widgets/display_picker.dart';
import '../../../market/presentation/widgets/bottom_dock.dart';
import '../../../meet/presentation/meet_labels.dart' show askLeave;
import '../../domain/entities/shop.dart';
import '../../shop_providers.dart';
import '../providers/shop_data_providers.dart';
import '../shop_labels.dart';
import '../widgets/display_field.dart';
import '../widgets/shop_fields.dart';
import '../widgets/shop_find.dart';
import '../widgets/shop_parts.dart';

const _maxPhotos = 5;

/// 어디에서 왔는지. [shopId]는 한 줄을 쓰거나 고칠 가게([asksListing]이면 맛집으로 등록해 달라고 요청한다),
/// [requestId]는 다시 요청할 끝난 요청이다. 둘 다 없으면 가게부터 찾는다.
typedef _Source = ({String? shopId, String? requestId, bool asksListing});

/// [shopId]가 있으면 그 가게에 한 줄을 쓰고, 없으면 등록을 요청한다. [old]는 그 가게에 이미 쓴 한 줄이다.
/// [open]이 있으면 이미 추천받는 중이라 그 요청으로 보낸다.
typedef _Start = ({List<ShopArea> areas, String? shopId, PickedShop? place, ShopReview? old, String? open});

final _startProvider = FutureProvider.autoDispose.family<_Start, _Source>((ref, source) async {
  final repository = ref.watch(shopRepositoryProvider);
  final areas = await repository.getAreas();
  if (source.requestId case final requestId?) {
    final request = await repository.getRequest(requestId);
    return (
      areas: areas,
      shopId: null,
      place: _pickedOf(request.shop, isFixed: false),
      old: request.isMine ? _usable(request.review) : null,
      open: null,
    );
  }
  final shopId = source.shopId;
  if (shopId == null) return (areas: areas, shopId: null, place: null, old: null, open: null);
  final (:shop, :requestId, isAgain: _, isSaved: _, menus: _, deals: _) = await repository.getShop(shopId);
  final reviews = await repository.getReviews(shopId, 0);
  final mine = reviews.items.where((review) => review.isMine).firstOrNull;
  final place = _pickedOf(shop, isFixed: true);
  if (source.asksListing && !shop.isListed) {
    return (areas: areas, shopId: null, place: place, old: _usable(mine), open: requestId);
  }
  // 추천받는 중인 요청에 쓴 한 줄은 고칠 수 없다
  final isRequested = mine?.isRequested ?? false;
  return (areas: areas, shopId: shop.id, place: place, old: mine, open: isRequested ? requestId : null);
});

/// 세종캠퍼스가 숨긴 한 줄은 요청에 이어 쓰지 않고 새로 쓴다.
ShopReview? _usable(ShopReview? review) => review?.hiddenReason == null ? review : null;

PickedShop _pickedOf(Shop shop, {required bool isFixed}) =>
    (key: (placeId: shop.placeId, query: shop.query), kind: shop.kind, areaId: shop.areaId, isFixed: isFixed);

/// 가게를 추천하거나 한 줄을 쓴다. [query]는 목록에서 찾던 말이다.
class ShopFormPage extends StatelessWidget {
  const ShopFormPage({super.key, this.shopId, this.requestId, this.asksListing = false, this.query = ''});

  final String? shopId;
  final String? requestId;
  final bool asksListing;
  final String query;

  @override
  Widget build(BuildContext context) => CommunityGate(
    failed: '추천을 쓸 준비를 하지 못했어요',
    frame: (body) => BackScaffold(body: body),
    builder: (me) => Consumer(
      builder: (context, ref, _) {
        final provider = _startProvider((shopId: shopId, requestId: requestId, asksListing: asksListing));
        final async = ref.watch(provider);
        return switch (async.value) {
          (open: final open?, areas: _, shopId: _, place: _, old: _) => _Redirect('$shopRequestsPath/$open'),
          final start? => _Form(me: me, start: start, query: query),
          null => BackScaffold(
            body: async.hasError && !async.isLoading
                ? MessageView.error(async.error!, title: '추천을 쓸 준비를 하지 못했어요', onRetry: () => ref.invalidate(provider))
                : const SkeletonForm(),
          ),
        };
      },
    ),
  );
}

/// 바로 다른 화면으로 바꾼다.
class _Redirect extends StatefulWidget {
  const _Redirect(this.path);

  final String path;

  @override
  State<_Redirect> createState() => _RedirectState();
}

class _RedirectState extends State<_Redirect> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) openInvited(context, widget.path);
    });
  }

  @override
  Widget build(BuildContext context) => const BackScaffold(body: SkeletonForm());
}

typedef _Draft = ({
  PickedShop? place,
  String content,
  String menu,
  List<ShopMood> moods,
  List<ShopPhoto> photos,
  AuthorDisplay display,
});

class _Form extends ConsumerStatefulWidget {
  const _Form({required this.me, required this.start, required this.query});

  final Me me;
  final _Start start;
  final String query;

  @override
  ConsumerState<_Form> createState() => _FormState();
}

class _FormState extends ConsumerState<_Form> with KeepsDraft<_Form, _Draft> {
  late final _content = TextEditingController(text: _old?.content);
  late final _menu = TextEditingController(text: _old?.menu);
  late PickedShop? _place = widget.start.place;
  late List<ShopMood> _moods = _old?.moods ?? const [];
  late List<ShopPhoto> _photos = _old?.photos ?? const [];
  late AuthorDisplay _display = _firstDisplay();
  late final _Draft _first;
  bool _uploading = false;
  bool _sending = false;

  ShopReview? get _old => widget.start.old;
  String? get _shopId => widget.start.shopId;
  bool get _isEditing => _shopId != null && _old != null;
  bool get _isDirty => draft != _first;

  /// 전에 익명으로 쓴 한 줄이 모르는 사이에 이름과 함께 보이지 않게 그때 고른 것을 따른다.
  AuthorDisplay _firstDisplay() {
    final old = _old;
    if (old == null) return AuthorDisplay.partial;
    return AuthorDisplay.values.where((it) => it.nameOf(widget.me) == old.author).firstOrNull ??
        AuthorDisplay.anonymous;
  }

  @override
  String get draftName => 'shop-review $_shopId ${widget.start.place?.key.placeId}';

  @override
  _Draft get draft =>
      (place: _place, content: _content.text, menu: _menu.text, moods: _moods, photos: _photos, display: _display);

  @override
  set draft(_Draft kept) {
    _place = kept.place;
    _content.text = kept.content;
    _menu.text = kept.menu;
    _moods = kept.moods;
    _photos = kept.photos;
    _display = kept.display;
  }

  @override
  void initState() {
    _first = draft;
    super.initState();
  }

  @override
  void dispose() {
    _content.dispose();
    _menu.dispose();
    super.dispose();
  }

  void _close() => context.canPop() ? context.pop() : context.go(nearbyPath);

  Future<void> _leave() async {
    if (_sending) return;
    // 다른 가게를 고르러 돌아가도 적은 것은 남는다
    if (_place != null && widget.start.place == null) return setState(() => _place = null);
    final title = _isEditing ? '고치지 않고 나갈까요?' : '올리지 않고 나갈까요?';
    if (!_isDirty || await askLeave(context, title: title, message: '적은 내용이 사라져요.') && mounted) _close();
  }

  void _pick(({String placeId, String query}) key, KnownShop? known) {
    FocusManager.instance.primaryFocus?.unfocus();
    if (_pathOf(known) case final path?) {
      context.push(path);
    } else if (known?.shopId case final shopId?) {
      context.push('$nearbyPath/new?shop=$shopId&as=request');
    } else {
      setState(() => _place = (key: key, kind: known?.kind, areaId: known?.areaId, isFixed: known != null));
    }
  }

  /// 이미 있는 가게면 그 가게나 추천받는 중인 요청의 주소.
  String? _pathOf(KnownShop? known) => switch (known) {
    (requestId: final requestId?, placeId: _, shopId: _, isListed: _, kind: _, areaId: _) =>
      '$shopRequestsPath/$requestId',
    (shopId: final shopId?, isListed: true, placeId: _, requestId: _, kind: _, areaId: _) => '$nearbyPath/$shopId',
    _ => null,
  };

  Future<void> _send() async {
    final repository = ref.read(shopRepositoryProvider), container = ProviderScope.containerOf(context);
    final place = _place!, shopId = _shopId, old = _old;
    final review = (
      content: _content.text.trim(),
      menu: _menu.text.trim(),
      moods: _moods,
      photoIds: [for (final photo in _photos) photo.id],
      display: _display,
    );
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _sending = true);
    try {
      if (shopId == null) {
        final id = await repository.createRequest(place, review);
        _done(container, '등록을 요청했어요. 추천을 받으면 알려 드릴게요', '$shopRequestsPath/$id');
      } else {
        await (old == null ? repository.createReview(shopId, review) : repository.updateReview(old.id, review));
        _done(container, _isEditing ? '고쳤어요' : '한 줄을 올렸어요', '$nearbyPath/$shopId');
      }
    } catch (error) {
      if (!mounted) return;
      AppHaptics.error();
      showErrorNotice(context, errorMessageOf(error));
      // 적는 사이에 다른 학생이 먼저 요청했으면 그 가게로 보낸다
      if (error is AppException && const {'SHOP_REQUESTED', 'SHOP_LISTED'}.contains(error.reason)) {
        await attempt(context, () async {
          final path = _pathOf((await repository.getKnown([place.key.placeId])).firstOrNull);
          if (path != null && mounted) context.pushReplacement(path);
        });
      }
      if (mounted) setState(() => _sending = false);
    }
  }

  void _done(ProviderContainer container, String message, String path) {
    refreshShops(container);
    if (!mounted) return;
    AppHaptics.success();
    showNotice(context, message);
    openInvited(context, path);
  }

  Future<void> _pickDisplay() async {
    final picked = await pickDisplay(context, me: widget.me, selected: _display);
    if (picked != null && mounted) setState(() => _display = picked);
  }

  @override
  Widget build(BuildContext context) {
    final place = _place;
    final isReady = place?.kind != null && _content.text.trim().isNotEmpty && !_uploading && !_sending;
    final canGoBackAsUsual = !_sending && !_isDirty;
    return BackScaffold(
      title: _isEditing
          ? '한 줄 고치기'
          : _shopId == null
          ? '가게 추천하기'
          : '한 줄 쓰기',
      onBack: canGoBackAsUsual ? null : _leave,
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              // 가게를 고르면 위에서부터 보인다
              key: ValueKey(place?.key),
              padding: const EdgeInsets.all(AppSpace.s20),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: place == null
                  ? ShopFind(
                      start: widget.query,
                      hint: '카카오맵에서 학교에서 3km 안의 가게를 찾아요. 24시간 안에 다른 학생의 추천을 받으면 등록해요.',
                      onPick: _pick,
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: AppSpace.s20,
                      children: _fields(place),
                    ),
            ),
          ),
          if (place != null)
            BottomDock(
              child: AppButton(
                label: _sending
                    ? '올리고 있어요'
                    : _isEditing
                    ? '고치기'
                    : _shopId == null
                    ? '등록 요청하기'
                    : '올리기',
                onPressed: isReady ? _send : null,
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _fields(PickedShop place) => [
    Semantics(
      header: true,
      child: Text(
        keepWords(_shopId == null ? '이 가게를 추천할까요?' : '어떤 가게예요?'),
        style: Theme.of(context).textTheme.headlineMedium,
      ),
    ),
    PickedPlaceBox(place.key, onRepick: widget.start.place == null ? () => setState(() => _place = null) : null),
    if (_shopId == null && !place.isFixed) ...[
      KindField(
        selected: place.kind,
        onSelect: (kind) => setState(() => _place = _with(place, kind: kind)),
      ),
      AreaField(
        areas: widget.start.areas,
        selected: place.areaId,
        onSelect: (id) =>
            setState(() => _place = (key: place.key, kind: place.kind, areaId: id, isFixed: place.isFixed)),
      ),
    ],
    AppTextField(
      label: '한 줄로 알려 주세요',
      hint: '예: 국물이 진하고 양이 많아요',
      controller: _content,
      maxLength: 60,
      onChanged: (_) => setState(() {}),
    ),
    AppTextField(label: '추천 메뉴 (안 적어도 돼요)', controller: _menu, maxLength: 20, onChanged: (_) => setState(() {})),
    MoodField(selected: _moods, onChanged: (moods) => setState(() => _moods = moods)),
    ShopPhotoField(
      photos: _photos,
      max: _maxPhotos,
      upload: ref.read(shopRepositoryProvider).uploadReviewPhoto,
      onChanged: (photos) => setState(() => _photos = photos),
      onBusy: (busy) => setState(() => _uploading = busy),
    ),
    if (!_isEditing) DisplayField(display: _display, me: widget.me, onTap: _pickDisplay),
    if (_shopId == null)
      ShopHint('${_old == null ? '' : '전에 쓴 한 줄을 고쳐서 요청에 함께 보여 줘요. '}24시간 안에 다른 학생의 추천을 받으면 등록하고 알려 드려요.'),
  ];

  PickedShop _with(PickedShop place, {required ShopKind kind}) =>
      (key: place.key, kind: kind, areaId: place.areaId, isFixed: place.isFixed);
}
