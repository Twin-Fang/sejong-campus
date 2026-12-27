import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../auth/presentation/keeps_draft.dart';
import '../../../community/presentation/community_labels.dart' show attempt;
import '../../../market/presentation/widgets/bottom_dock.dart';
import '../../../meet/presentation/meet_labels.dart' show askLeave;
import '../../../official/domain/entities/official.dart';
import '../../../official/presentation/official_labels.dart';
import '../../../official/presentation/widgets/follow_buttons.dart' show ButtonsInRow;
import '../../../official/presentation/widgets/official_view.dart';
import '../../domain/entities/shop.dart';
import '../../shop_providers.dart';
import '../providers/place_book.dart';
import '../providers/shop_data_providers.dart';
import '../shop_labels.dart';
import '../widgets/deal_fields.dart';
import '../widgets/shop_find.dart';

String _dealsPath(String accountId) => '${accountPath(accountId)}?tab=deals';

/// 올린 뒤나 나갈 때 단체의 제휴 탭으로 돌아간다.
void _leaveTo(BuildContext context, String accountId) {
  final matches = GoRouter.of(context).routerDelegate.currentConfiguration.matches;
  final isBehind = matches.length > 1 && matches[matches.length - 2].matchedLocation == accountPath(accountId);
  isBehind ? context.pop() : context.pushReplacement(_dealsPath(accountId));
}

/// 맡은 단체의 이름으로 제휴를 올린다. 여러 매장을 담아 한 번에 올린다.
class DealsFormPage extends StatelessWidget {
  const DealsFormPage({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context) => OfficialView(
    id: id,
    title: '제휴 올리기',
    builder: (account) => account.role != null && account.open
        ? _DealsForm(account)
        : const BackScaffold(
            title: '제휴 올리기',
            body: MessageView(message: '이 단체를 맡은 학생만 올릴 수 있어요.'),
          ),
  );
}

typedef _Kept = ({List<DealDraft> basket, DealDraft deal, bool isFinding});

class _DealsForm extends ConsumerStatefulWidget {
  const _DealsForm(this.account);

  final OfficialProfile account;

  @override
  ConsumerState<_DealsForm> createState() => _DealsFormState();
}

class _DealsFormState extends ConsumerState<_DealsForm> with KeepsDraft<_DealsForm, _Kept> {
  List<DealDraft> _basket = const [];
  DealDraft _deal = emptyDeal;
  bool _isFinding = true;
  bool _uploading = false;
  bool _sending = false;

  /// 매장을 담을 때마다 찾기 칸과 적는 칸을 새로 만든다.
  int _round = 0;

  OfficialProfile get _account => widget.account;
  bool get _isReady => _deal.isReady && !_uploading && !_sending;
  bool get _isDirty => _basket.isNotEmpty || _deal != emptyDeal;
  List<DealDraft> get _all => _isReady && !_isFinding ? [..._basket, _deal] : _basket;

  @override
  String get draftName => 'deals ${_account.id}';

  @override
  _Kept get draft => (basket: _basket, deal: _deal, isFinding: _isFinding);

  @override
  set draft(_Kept kept) {
    _basket = kept.basket;
    _deal = kept.deal;
    _isFinding = kept.isFinding;
  }

  Future<void> _leave() async {
    if (_sending) return;
    if (!_isFinding) return setState(() => _isFinding = true);
    if (await askLeave(context, title: '올리지 않고 나갈까요?', message: '담은 매장과 적은 내용이 사라져요.') && mounted) {
      _leaveTo(context, _account.id);
    }
  }

  /// 매장을 고르면 그 매장의 구역이 저절로 들어간다.
  void _pick(PickedShop? shop) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _deal = _deal.withShop(shop, areaId: shop == null ? null : shop.areaId ?? _deal.areaId);
      _isFinding = false;
      _round++;
    });
  }

  void _keep() {
    final placeId = _deal.shop?.key.placeId;
    if (placeId != null && _basket.any((deal) => deal.shop?.key.placeId == placeId)) {
      return showNotice(context, '이미 담은 매장이에요', kind: NoticeKind.undone);
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _basket = [..._basket, _deal];
      // 구역과 기간은 다음 매장도 같을 때가 많아 남긴다
      _deal = emptyDeal.withSame(_deal);
      _isFinding = true;
      _round++;
    });
    showNotice(context, '담았어요. 다음 매장을 골라 주세요');
  }

  Future<void> _send() async {
    final deals = _all, container = ProviderScope.containerOf(context);
    final names = await _namesOf(deals);
    if (!mounted) return;
    final confirmed = await showConfirmDialog(
      context,
      title: '${_account.name} 이름으로 ${deals.length}곳을 올릴까요?',
      message: '$names. 올리면 제휴 매장에 바로 보여요.',
      confirmLabel: '올리기',
    );
    if (!confirmed || !mounted) return;
    setState(() => _sending = true);
    final repository = ref.read(shopRepositoryProvider);
    final sent = await attempt(
      context,
      () => repository.createDeals(_account.id, [for (final deal in deals) deal.toRequest()]),
    );
    if (sent) refreshShops(container);
    if (!mounted) return;
    if (!sent) return setState(() => _sending = false);
    AppHaptics.success();
    showNotice(context, '${deals.length}곳을 올렸어요');
    _leaveTo(context, _account.id);
  }

  /// 묻는 창에 보일 이름. 카카오맵에서 받지 못했으면 검색어다.
  Future<String> _namesOf(List<DealDraft> deals) async {
    final book = ref.read(placeBookProvider.notifier);
    final names = <String>[];
    for (final deal in deals) {
      final shop = deal.shop;
      if (shop == null) {
        names.add(deal.name.trim());
        continue;
      }
      final place = await book.find(shop.key).then<String?>((it) => it?.name, onError: (_) => null);
      names.add(place ?? shop.key.query);
    }
    return names.join(', ');
  }

  void _openBasket() => showAppBottomSheet<void>(
    context,
    builder: (_) => StatefulBuilder(
      builder: (context, redraw) => _BasketSheet(
        deals: _basket,
        onRemove: (deal) {
          setState(() => _basket = [..._basket.where((it) => it != deal)]);
          _basket.isEmpty ? Navigator.pop(context) : redraw(() {});
        },
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final count = _all.length;
    return BackScaffold(
      title: '제휴 올리기',
      onBack: _isFinding && !_isDirty ? null : _leave,
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              key: ValueKey((_isFinding, _round)),
              padding: const EdgeInsets.all(AppSpace.s20),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpace.s20,
                children: [
                  PostingAs(name: _account.name, logoUrl: _account.logoUrl),
                  if (_basket.isNotEmpty) _basketRow(),
                  if (_isFinding)
                    ShopFind(
                      hint: '카카오맵에서 학교 주변 매장을 찾아요.',
                      onPick: (key, known) =>
                          _pick((key: key, kind: known?.kind, areaId: known?.areaId, isFixed: known != null)),
                      onOther: () => _pick(null),
                    )
                  else
                    DealFields(
                      draft: _deal,
                      onChanged: (deal) => setState(() => _deal = deal),
                      onBusy: (busy) => setState(() => _uploading = busy),
                      onRepick: () => setState(() => _isFinding = true),
                    ),
                ],
              ),
            ),
          ),
          if (!_isFinding)
            BottomDock(
              child: ButtonsInRow([
                AppButton(label: '담고 다음 매장', neutral: true, onPressed: _isReady ? _keep : null),
                AppButton(
                  label: _sending
                      ? '올리고 있어요'
                      : count > 1
                      ? '$count곳 올리기'
                      : '올리기',
                  onPressed: _isReady ? _send : null,
                ),
              ]),
            )
          else if (_basket.isNotEmpty)
            BottomDock(
              child: AppButton(label: '${_basket.length}곳 올리기', onPressed: _sending ? null : _send),
            ),
        ],
      ),
    );
  }

  Widget _basketRow() {
    final textTheme = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: _openBasket,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Row(
              spacing: AppSpace.s14,
              children: [
                const LineIcon(checkPath),
                Expanded(child: Text('담은 매장 ${_basket.length}곳', style: textTheme.bodyLarge)),
                LineIcon(nextPath, size: 20, color: context.colors.fgSubtle),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BasketSheet extends StatelessWidget {
  const _BasketSheet({required this.deals, required this.onRemove});

  final List<DealDraft> deals;
  final ValueChanged<DealDraft> onRemove;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(header: true, child: Text('담은 매장 ${deals.length}곳', style: textTheme.headlineSmall)),
          const SizedBox(height: AppSpace.s8),
          for (final deal in deals)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpace.s10),
              child: Row(
                spacing: AppSpace.s12,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DealName(deal, style: textTheme.bodyLarge),
                        Text(keepWords(deal.benefit), style: textTheme.bodyMedium),
                      ],
                    ),
                  ),
                  AppButton(label: '빼기', neutral: true, compact: true, onPressed: () => onRemove(deal)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// 올린 제휴를 고친다. 끝난 제휴면 다시 시작한다.
class DealEditPage extends StatelessWidget {
  const DealEditPage({super.key, required this.id, required this.dealId});

  final String id;
  final String dealId;

  static const _title = '제휴 고치기';

  @override
  Widget build(BuildContext context) => OfficialView(
    id: id,
    title: _title,
    builder: (account) {
      if (account.role == null || !account.open) {
        return const BackScaffold(
          title: _title,
          body: MessageView(message: '이 단체를 맡은 학생만 고칠 수 있어요.'),
        );
      }
      return Consumer(
        builder: (context, ref, _) {
          final provider = accountDealsProvider(id), async = ref.watch(provider);
          final deal = async.value?.where((deal) => deal.id == dealId).firstOrNull;
          if (deal != null) return _EditForm(account: account, deal: deal);
          return BackScaffold(
            title: _title,
            body: switch (async) {
              AsyncValue(hasValue: true) => const MessageView(message: '지금은 볼 수 없는 제휴예요.'),
              AsyncValue(isLoading: false, :final error?) => MessageView.error(
                error,
                title: '제휴를 불러오지 못했어요',
                onRetry: () => ref.invalidate(provider),
              ),
              _ => const SkeletonForm(),
            },
          );
        },
      );
    },
  );
}

class _EditForm extends ConsumerStatefulWidget {
  const _EditForm({required this.account, required this.deal});

  final OfficialProfile account;
  final ShopDeal deal;

  @override
  ConsumerState<_EditForm> createState() => _EditFormState();
}

class _EditFormState extends ConsumerState<_EditForm> with KeepsDraft<_EditForm, DealDraft> {
  late final DealDraft _first = DealDraft.of(widget.deal);
  late DealDraft _deal = _first;
  bool _uploading = false;
  bool _sending = false;

  @override
  String get draftName => 'deal ${widget.deal.id}';

  @override
  DealDraft get draft => _deal;

  @override
  set draft(DealDraft kept) => _deal = kept;

  Future<void> _leave() async {
    if (_sending) return;
    if (await askLeave(context, title: '고치지 않고 나갈까요?', message: '적은 내용이 사라져요.') && mounted) {
      _leaveTo(context, widget.account.id);
    }
  }

  Future<void> _send() async {
    final container = ProviderScope.containerOf(context), repository = ref.read(shopRepositoryProvider);
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _sending = true);
    final sent = await attempt(
      context,
      () => repository.updateDeal(widget.account.id, widget.deal.id, _deal.toRequest()),
    );
    if (!mounted) return;
    if (!sent) return setState(() => _sending = false);
    AppHaptics.success();
    showNotice(context, widget.deal.isEnded ? '제휴를 다시 시작했어요' : '고쳤어요');
    _leaveTo(context, widget.account.id);
    refreshShops(container);
  }

  @override
  Widget build(BuildContext context) => BackScaffold(
    title: widget.deal.isEnded ? '제휴 다시 하기' : DealEditPage._title,
    onBack: _deal == _first && !_sending ? null : _leave,
    body: Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpace.s20),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.s20,
              children: [
                PostingAs(name: widget.account.name, logoUrl: widget.account.logoUrl),
                DealFields(
                  draft: _deal,
                  onChanged: (deal) => setState(() => _deal = deal),
                  onBusy: (busy) => setState(() => _uploading = busy),
                ),
              ],
            ),
          ),
        ),
        BottomDock(
          child: AppButton(
            label: _sending
                ? '보내고 있어요'
                : widget.deal.isEnded
                ? '다시 하기'
                : '고치기',
            onPressed: _deal.isReady && !_uploading && !_sending ? _send : null,
          ),
        ),
      ],
    ),
  );
}
