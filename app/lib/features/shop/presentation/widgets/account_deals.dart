import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../community/presentation/community_labels.dart' show attempt;
import '../../../me/presentation/widgets/detail_layout.dart' show currentOf;
import '../../domain/entities/shop.dart';
import '../../shop_providers.dart';
import '../providers/shop_data_providers.dart';
import 'shop_lists.dart';
import 'shop_parts.dart';
import 'shop_rows.dart';

/// 단체 프로필의 제휴 탭. 맡은 학생([isManaged])은 여기에서 올리고 고친다. [path]는 단체의 주소다.
class AccountDeals extends ConsumerStatefulWidget {
  const AccountDeals(this.accountId, {super.key, required this.path, required this.isManaged});

  final String accountId;
  final String path;
  final bool isManaged;

  @override
  ConsumerState<AccountDeals> createState() => _AccountDealsState();
}

class _AccountDealsState extends ConsumerState<AccountDeals> {
  bool _showsBars = false;
  bool _busy = false;

  String get _home => '${widget.path}/deals';

  /// 하고 있는 제휴는 끝내고, 끝난 제휴는 지운다.
  Future<void> _remove(ShopDeal deal) async {
    final deletes = deal.isEnded, container = ProviderScope.containerOf(context);
    final repository = ref.read(shopRepositoryProvider);
    final confirmed = await showConfirmDialog(
      context,
      title: deletes ? '제휴를 지울까요?' : '제휴를 지금 끝낼까요?',
      message: deletes ? '끝난 제휴에서도 사라지고 되돌릴 수 없어요.' : '바로 끝난 제휴로 옮겨요. 나중에 다시 할 수 있어요.',
      confirmLabel: deletes ? '지우기' : '끝내기',
    );
    if (!confirmed || !mounted) return;
    setState(() => _busy = true);
    final done = await attempt(
      context,
      () => deletes ? repository.deleteDeal(widget.accountId, deal.id) : repository.endDeal(widget.accountId, deal.id),
    );
    refreshShops(container);
    if (!mounted) return;
    setState(() => _busy = false);
    if (done) showNotice(context, deletes ? '제휴를 지웠어요' : '제휴를 끝냈어요');
  }

  @override
  Widget build(BuildContext context) {
    final provider = accountDealsProvider(widget.accountId), async = ref.watch(provider);
    final deals = currentOf(async);
    return SliverMainAxisGroup(
      slivers: [
        if (deals == null)
          pendingShops(async, '제휴를 불러오지 못했어요.', () => ref.invalidate(provider))
        else if (widget.isManaged)
          ..._managed(deals)
        else
          ...dealSlivers(
            ref,
            deals: deals,
            empty: '매장과 제휴를 맺으면 여기에서 볼 수 있어요.',
            showsBars: _showsBars,
            onShowBars: () => setState(() => _showsBars = true),
          ),
      ],
    );
  }

  List<Widget> _managed(List<ShopDeal> deals) {
    final now = deals.where((deal) => !deal.isEnded).toList(), ended = deals.where((deal) => deal.isEnded).toList();
    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s20, AppSpace.s20, AppSpace.s6),
          child: AppButton(label: '제휴 올리기', onPressed: () => context.push('$_home/new')),
        ),
      ),
      if (now.isEmpty)
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s16),
            child: ShopHint('매장과 맺은 제휴를 올리면 학교 주변의 제휴 매장에 보여요.'),
          ),
        ),
      _rows(now),
      if (ended.isNotEmpty) ...[const SliverToBoxAdapter(child: ShopGroupTitle('끝난 제휴')), _rows(ended)],
    ];
  }

  Widget _rows(List<ShopDeal> deals) => SliverList.separated(
    itemCount: deals.length,
    separatorBuilder: (_, _) => const Divider(indent: AppSpace.s20, endIndent: AppSpace.s20),
    itemBuilder: (_, index) {
      bringDeals(ref, deals, index);
      return _managedRow(deals[index]);
    },
  );

  Widget _managedRow(ShopDeal deal) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      DealRow(deal, canOpen: false),
      Padding(
        padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (deal.hiddenReason case final reason?) ShopHiddenNote('세종캠퍼스에서 숨겨 학생에게 보이지 않아요. 까닭: $reason'),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpace.s8,
              runSpacing: AppSpace.s8,
              children: [
                Text(
                  keepWords(deal.uploader == null ? '세종캠퍼스나 탈퇴한 학생이 올렸어요' : '${deal.uploader} 님이 올렸어요'),
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: AppSpace.s8,
                  children: [
                    AppButton(
                      label: deal.isEnded ? '다시 하기' : '고치기',
                      neutral: true,
                      compact: true,
                      onPressed: _busy ? null : () => context.push('$_home/${deal.id}'),
                    ),
                    AppButton(
                      label: deal.isEnded ? '지우기' : '끝내기',
                      neutral: true,
                      compact: true,
                      onPressed: _busy ? null : () => _remove(deal),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    ],
  );
}
