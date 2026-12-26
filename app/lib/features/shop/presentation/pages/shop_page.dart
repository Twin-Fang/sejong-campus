import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/format.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/solid_scenes.dart';
import '../../../community/presentation/community_labels.dart' show attempt;
import '../../../community/presentation/widgets/choice_sheet.dart';
import '../../../community/presentation/widgets/content_menu.dart' show morePath;
import '../../../me/presentation/widgets/detail_layout.dart' show currentOf;
import '../../../official/presentation/widgets/official_logo.dart';
import '../../domain/entities/shop.dart';
import '../../domain/repositories/shop_repository.dart';
import '../../shop_providers.dart';
import '../providers/shop_data_providers.dart';
import '../shop_labels.dart';
import '../widgets/shop_detail.dart';
import '../widgets/shop_parts.dart';
import '../widgets/shop_reviews.dart';

const _againPath = 'M5 11a7 7 0 0 1 12-4l2 2M19 5v4h-4M19 13a7 7 0 0 1-12 4l-2-2M5 19v-4h4';
const _wayPath = 'M12 3.5 20.5 12 12 20.5 3.5 12ZM9.5 14v-2.5h5M12.5 9.5l2 2-2 2';

/// 가게 하나.
class ShopDetailPage extends ConsumerWidget {
  const ShopDetailPage({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = shopDetailProvider(id), async = ref.watch(provider);
    if (!async.isLoading && isShopGone(async.error)) return const ShopGone();
    return switch (currentOf(async)) {
      final detail? => _Shop(detail),
      null => BackScaffold(
        body: async.hasError && !async.isLoading
            ? MessageView.error(async.error!, title: '가게를 불러오지 못했어요', onRetry: () => ref.invalidate(provider))
            : const SkeletonDetail(top: Skeleton(height: 200, radius: AppRadius.r4), facts: 2),
      ),
    };
  }
}

/// 없거나, 숨겼거나, 볼 수 없는 가게.
class ShopGone extends StatelessWidget {
  const ShopGone({super.key});

  @override
  Widget build(BuildContext context) {
    void leave() => context.canPop() ? context.pop() : context.go(nearbyPath);
    return BackScaffold(
      body: MessageView(
        scene: SolidScene.lost,
        title: '지금은 볼 수 없는 가게예요',
        message: '주소가 바뀌었거나 내린 가게일 수 있어요.',
        actionLabel: '뒤로 가기',
        onAction: leave,
      ),
    );
  }
}

class _Shop extends ConsumerStatefulWidget {
  const _Shop(this.detail);

  final ShopDetail detail;

  @override
  ConsumerState<_Shop> createState() => _ShopState();
}

class _ShopState extends ConsumerState<_Shop> with BringsPlace<_Shop> {
  late bool _isAgain = widget.detail.isAgain;
  late bool _isSaved = widget.detail.isSaved;
  bool _busy = false;

  @override
  Shop get shownShop => widget.detail.shop;

  int get _againCount => shownShop.againCount + (_isAgain ? 1 : 0) - (widget.detail.isAgain ? 1 : 0);

  @override
  void didUpdateWidget(_Shop old) {
    super.didUpdateWidget(old);
    if (old.detail == widget.detail) return;
    _isAgain = widget.detail.isAgain;
    _isSaved = widget.detail.isSaved;
  }

  Future<void> _refresh() async {
    try {
      ref
        ..invalidate(shopDetailProvider(shownShop.id))
        ..invalidate(shopReviewsProvider(shownShop.id));
      await Future.wait([ref.read(shopDetailProvider(shownShop.id).future), bringPlace()]);
    } catch (error) {
      if (mounted) showErrorNotice(context, errorMessageOf(error));
    }
  }

  Future<void> _mark(
    Future<void> Function(ShopRepository repository) request, {
    required bool on,
    required String done,
    required VoidCallback apply,
  }) async {
    if (_busy) return;
    setState(() => _busy = true);
    final sent = await attempt(context, () => request(ref.read(shopRepositoryProvider)));
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (sent) apply();
    });
    if (!sent) return;
    AppHaptics.success();
    showNotice(context, done, kind: on ? NoticeKind.done : NoticeKind.undone);
    // 뒤에 있는 목록의 수와 저장한 가게가 달라졌다
    ref
      ..invalidate(shopsProvider)
      ..invalidate(savedShopsProvider);
  }

  void _toggleAgain() {
    final on = !_isAgain;
    _mark(
      (repository) => repository.setAgain(shownShop.id, on: on),
      on: on,
      done: on ? '또 갈래요에 더했어요' : '또 갈래요를 뺐어요',
      apply: () => _isAgain = on,
    );
  }

  void _toggleSaved() {
    final on = !_isSaved;
    _mark(
      (repository) => repository.setSaved(shownShop.id, on: on),
      on: on,
      done: on ? '저장했어요' : '저장을 풀었어요',
      apply: () => _isSaved = on,
    );
  }

  Future<void> _openMenu() async {
    final reports = await showChoiceSheet(
      context,
      title: '무엇을 할까요?',
      choices: const [
        (value: true, label: '정보가 달라요', detail: '다른 가게가 나오거나, 닫았거나, 제휴가 다를 때'),
        (value: false, label: '가게 주인이에요', detail: '정보를 고치거나 내려 달라고 할 수 있어요'),
      ],
    );
    if (reports == null || !mounted) return;
    if (!reports) {
      context.push('/me/inquiries');
      return;
    }
    final repository = ref.read(shopRepositoryProvider);
    final sent = await showAppBottomSheet<bool>(
      context,
      builder: (_) => _ReportSheet((reason, detail) => repository.report(shownShop.id, reason, detail)),
    );
    if (sent == true && mounted) showNotice(context, '알려 줘서 고마워요. 확인하고 고칠게요');
  }

  @override
  Widget build(BuildContext context) {
    final (:shop, isAgain: _, isSaved: _, :menus, :deals, :requestId) = widget.detail;
    final photo = deals.where((deal) => deal.photo != null && !deal.isEnded).firstOrNull?.photo;
    return BackScaffold(
      actions: [
        IconButton(
          tooltip: '가게 더 보기',
          onPressed: _openMenu,
          icon: LineIcon(morePath, color: context.colors.fgSubtle),
        ),
        const SizedBox(width: AppSpace.s8),
      ],
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: AppSpace.s32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ShopHead(shop, photo: photo),
              _acts(shop),
              // 하고 있는 제휴가 없을 때만 끝난 제휴 하나를 보인다
              for (final (index, deal) in deals.indexed)
                if (!deal.isEnded || index == 0) _DealBox(deal),
              ShopWhere(shop, menus: menus),
              ShopReviews(shop.id),
              if (!shop.isListed) ..._recommend(shop, requestId),
            ],
          ),
        ),
      ),
    );
  }

  Widget _acts(Shop shop) => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpace.s12, AppSpace.s12, AppSpace.s12, AppSpace.s8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Act(
          icon: _againPath,
          label: _againCount > 0 ? '또 갈래요 ${commaText(_againCount)}' : '또 갈래요',
          isOn: _isAgain,
          onTap: _busy ? null : _toggleAgain,
        ),
        _Act(
          icon: bookmarkPath,
          label: _isSaved ? '저장했어요' : '저장하기',
          isOn: _isSaved,
          isFilled: _isSaved,
          onTap: _busy ? null : _toggleSaved,
        ),
        _Act(icon: _wayPath, label: '길 찾기', onTap: () => openKakao(context, shop.wayUrl)),
      ],
    ),
  );

  /// 추천 맛집이 아니면 맛집으로 추천하는 길을 보인다.
  List<Widget> _recommend(Shop shop, String? requestId) => [
    ShopSectionTitle(
      '추천 맛집',
      action: requestId == null ? '맛집으로 추천하기' : '추천하러 가기',
      onAction: () => context.push(
        requestId == null ? '$nearbyPath/new?shop=${shop.id}&as=request' : '$shopRequestsPath/$requestId',
      ),
    ),
    Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s16),
      child: ShopHint(requestId == null ? '제휴하는 매장이에요. 가 봤는데 좋았다면 맛집으로 추천해 보세요.' : '맛집으로 등록하려고 다른 학생의 추천을 받고 있어요.'),
    ),
  ];
}

/// 가게에서 하는 일 하나. [isOn]이 있으면 켜고 끄는 것이다.
class _Act extends StatelessWidget {
  const _Act({required this.icon, required this.label, required this.onTap, this.isOn, this.isFilled = false});

  final String icon;
  final String label;
  final bool? isOn;
  final bool isFilled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = isOn == true ? context.colors.fgBrand : context.colors.fgNeutral;
    return Expanded(
      child: MergeSemantics(
        child: Semantics(
          button: true,
          toggled: isOn,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.r3),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4, vertical: AppSpace.s10),
              child: Column(
                spacing: AppSpace.s6,
                children: [
                  LineIcon(icon, size: 26, color: color, filled: isFilled),
                  Text(
                    keepWords(label),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: color),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DealBox extends StatelessWidget {
  const _DealBox(this.deal);

  final ShopDeal deal;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final ShopDeal(:benefit, :terms, :endsOn, :account) = deal;
    if (deal.isEnded) {
      return ShopBox(
        isFaded: true,
        children: [
          Text('끝난 제휴예요', style: textTheme.titleLarge?.copyWith(color: context.colors.fgMuted)),
          Text(
            keepWords([benefit, if (endsOn != null) '${endsText(endsOn)} 했어요'].join(' · ')),
            style: textTheme.bodyMedium,
          ),
        ],
      );
    }
    return ShopBox(
      children: [
        Semantics(header: true, child: Text(keepWords(benefit), style: textTheme.headlineMedium)),
        if (terms.isNotEmpty) Text(keepWords(terms), style: textTheme.bodyLarge),
        if (endsOn != null) Text(endsText(endsOn), style: textTheme.bodyMedium),
        const Divider(height: AppSpace.s24),
        Text(
          keepWords('매장에서 학생증이나 모바일 학생증을 보여 주세요.'),
          style: textTheme.bodyMedium?.copyWith(color: context.colors.fgNeutral),
        ),
        MergeSemantics(
          child: Semantics(
            button: true,
            child: InkWell(
              onTap: () => context.push('/community/accounts/${account.id}?tab=deals'),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Row(
                  spacing: AppSpace.s8,
                  children: [
                    OfficialLogo(name: account.name, url: account.logoUrl, size: 28),
                    Flexible(child: OfficialName(account.name, style: textTheme.bodyLarge)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// 무엇이 다른지 고르고 알린다. 보냈으면 true로 닫힌다.
class _ReportSheet extends StatefulWidget {
  const _ReportSheet(this.send);

  final Future<void> Function(ShopReportReason reason, String detail) send;

  @override
  State<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends State<_ReportSheet> {
  final _detail = TextEditingController();
  ShopReportReason? _reason;
  bool _busy = false;

  @override
  void dispose() {
    _detail.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() => _busy = true);
    final sent = await attempt(context, () => widget.send(_reason!, _detail.text.trim()));
    if (!mounted) return;
    sent ? Navigator.pop(context, true) : setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(header: true, child: Text('무엇이 달라요?', style: textTheme.headlineSmall)),
          const SizedBox(height: AppSpace.s8),
          for (final reason in ShopReportReason.values)
            ListTile(
              contentPadding: EdgeInsets.zero,
              selected: reason == _reason,
              title: Text(keepWords(reason.label), style: textTheme.bodyLarge),
              trailing: reason == _reason ? LineIcon(checkPath, color: context.colors.fgBrand) : null,
              onTap: () {
                AppHaptics.select();
                setState(() => _reason = reason);
              },
            ),
          const SizedBox(height: AppSpace.s12),
          AppTextField(
            label: '자세한 내용 (안 적어도 돼요)',
            controller: _detail,
            maxLength: 200,
            minLines: 3,
            maxLines: 5,
            keyboardType: TextInputType.multiline,
          ),
          const SizedBox(height: AppSpace.s16),
          AppButton(label: '알리기', onPressed: _reason == null || _busy ? null : _send),
        ],
      ),
    );
  }
}
