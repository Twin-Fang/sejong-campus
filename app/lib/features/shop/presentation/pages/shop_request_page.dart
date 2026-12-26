import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../community/presentation/community_labels.dart' show attempt;
import '../../../community/presentation/widgets/community_gate.dart';
import '../../../market/presentation/widgets/people_count.dart' show PeopleBar;
import '../../../me/presentation/widgets/detail_layout.dart' show currentOf;
import '../../domain/entities/shop.dart';
import '../../shop_providers.dart';
import '../providers/shop_data_providers.dart';
import '../shop_labels.dart';
import '../widgets/shop_detail.dart';
import '../widgets/shop_parts.dart';
import '../widgets/shop_reviews.dart';
import 'shop_page.dart' show ShopGone;

/// 추천받는 중인 가게 하나.
class ShopRequestPage extends StatelessWidget {
  const ShopRequestPage({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context) => CommunityGate(
    failed: '가게를 불러오지 못했어요',
    frame: (body) => BackScaffold(body: body),
    builder: (_) => Consumer(
      builder: (context, ref, _) {
        final provider = shopRequestProvider(id), async = ref.watch(provider);
        if (!async.isLoading && isShopGone(async.error)) return const ShopGone();
        return switch (currentOf(async)) {
          final request? => _Request(request),
          null => BackScaffold(
            body: async.hasError && !async.isLoading
                ? MessageView.error(async.error!, title: '가게를 불러오지 못했어요', onRetry: () => ref.invalidate(provider))
                : const SkeletonDetail(top: Skeleton(height: 200, radius: AppRadius.r4), facts: 2),
          ),
        };
      },
    ),
  );
}

class _Request extends ConsumerStatefulWidget {
  const _Request(this.request);

  final ShopRequest request;

  @override
  ConsumerState<_Request> createState() => _RequestState();
}

class _RequestState extends ConsumerState<_Request> with BringsPlace<_Request> {
  bool _busy = false;

  ShopRequest get _request => widget.request;

  @override
  Shop get shownShop => _request.shop;

  Future<void> _refresh() async {
    try {
      ref.invalidate(shopRequestProvider(_request.id));
      await Future.wait([ref.read(shopRequestProvider(_request.id).future), bringPlace()]);
    } catch (error) {
      if (mounted) showErrorNotice(context, errorMessageOf(error));
    }
  }

  /// 그사이 끝났거나 등록했으면 까닭을 알리고 지금 상태를 다시 받는다.
  Future<void> _vote() async {
    final container = ProviderScope.containerOf(context);
    setState(() => _busy = true);
    ShopRequest? voted;
    await attempt(context, () async => voted = await ref.read(shopRepositoryProvider).vote(_request.id));
    if (mounted && voted != null) {
      AppHaptics.success();
      showNotice(context, voted!.state == ShopRequestState.listed ? '추천 맛집으로 등록했어요' : '추천했어요');
    }
    refreshShops(container);
    try {
      await container.read(shopRequestProvider(_request.id).future);
    } catch (_) {
      // 바뀐 것은 이미 알렸다. 당겨서 다시 받을 수 있다
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final ShopRequest(:shop, :review) = _request;
    return BackScaffold(
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: AppSpace.s32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ShopHead(shop),
              const SizedBox(height: AppSpace.s4),
              ShopBox(children: _votes()),
              ShopWhere(shop),
              const ShopSectionTitle('추천한 까닭'),
              if (review != null)
                ReviewItem(review)
              else
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s16),
                  child: ShopHint('지금은 볼 수 없는 한 줄이에요.'),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// 받은 추천과 할 일. 상태에 따라 하나만 보인다.
  List<Widget> _votes() {
    final textTheme = Theme.of(context).textTheme;
    final ShopRequest(:votes, :required, :state, :closedReason) = _request;
    Widget title(String text) => Semantics(header: true, child: Text(keepWords(text), style: textTheme.headlineSmall));
    Widget text(String text, {bool strong = false}) =>
        Text(keepWords(text), style: strong ? textTheme.bodyLarge : textTheme.bodyMedium);
    Widget button(String label, VoidCallback? onPressed) => Padding(
      padding: const EdgeInsets.only(top: AppSpace.s12),
      child: AppButton(label: label, onPressed: onPressed),
    );
    final again = button('다시 요청하기', () => context.push('$nearbyPath/new?request=${_request.id}'));
    return switch (state) {
      ShopRequestState.open => [
        title('추천 $votes/$required'),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.s4),
          child: Semantics(
            label: '받은 추천',
            value: '$required개 가운데 $votes개',
            child: ExcludeSemantics(
              child: PeopleBar(count: votes, capacity: required),
            ),
          ),
        ),
        text('${timeLeftText(_request.expiresAt)}. $required개를 채우면 바로 등록해요.'),
        if (_request.isMine)
          text('내가 요청했어요. 다른 학생의 추천을 기다리고 있어요.', strong: true)
        else
          button(_request.isVoted ? '추천했어요' : '나도 추천하기', _request.isVoted || _busy ? null : _vote),
      ],
      ShopRequestState.listed => [title('추천 맛집으로 등록했어요'), button('가게 보기', () => context.push(shownShop.path))],
      ShopRequestState.ended => [
        title('24시간 안에 추천을 다 받지 못했어요'),
        text('추천 $votes개를 받았어요. 다시 요청하면 처음부터 24시간 동안 받아요.'),
        again,
      ],
      ShopRequestState.closed => [
        title(closedReason == null ? '추천받기를 그만둔 가게예요' : '세종캠퍼스에서 요청을 내렸어요'),
        text(closedReason == null ? '좋아하는 가게라면 새로 요청할 수 있어요.' : '까닭: $closedReason'),
        again,
      ],
    };
  }
}
