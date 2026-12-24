import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/solid_scenes.dart';
import '../../../../core/widgets/state_label.dart';
import '../../domain/entities/market_community.dart';
import '../../domain/entities/market_item.dart';
import '../../market_providers.dart';
import '../market_labels.dart';
import '../providers/market_data_providers.dart';
import '../widgets/comment_section.dart';
import '../widgets/content_menu.dart';

const _photoSize = 280.0;

class MarketDetailPage extends ConsumerWidget {
  const MarketDetailPage({super.key, required this.id, required this.seller});

  final String id;
  final MarketSeller seller;

  Future<void> _refresh(BuildContext context, WidgetRef ref) async {
    try {
      ref
        ..invalidate(marketDetailProvider(id))
        ..invalidate(marketCommentsProvider(id));
      await ref.read(marketDetailProvider(id).future);
    } catch (error) {
      // 보던 내용은 그대로 두고 실패만 알린다
      if (context.mounted) showErrorNotice(context, errorMessageOf(error));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final found = ref.watch(marketDetailProvider(id));
    return BackScaffold(
      title: '책 장터',
      body: switch (found) {
        AsyncValue(:final value?, isReloading: false) => Column(
          children: [
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => _refresh(context, ref),
                child: _Body(detail: value),
              ),
            ),
            CommentBar(postId: id, seller: seller),
          ],
        ),
        AsyncValue(isLoading: true) => const SkeletonDetail(
          top: Skeleton(width: 240, height: 240, radius: AppRadius.r4),
          facts: 4,
        ),
        AsyncValue(error: AppException(statusCode: 400 || 404)) => MessageView(
          scene: SolidScene.lost,
          message: '책을 찾지 못했어요',
          actionLabel: '책 장터로 가기',
          onAction: () => context.go('/market'),
        ),
        AsyncValue(:final error?) => MessageView.error(error, onRetry: () => ref.invalidate(marketDetailProvider(id))),
        _ => const SizedBox.shrink(),
      },
    );
  }
}

class _Body extends ConsumerStatefulWidget {
  const _Body({required this.detail});

  final MarketDetail detail;

  @override
  ConsumerState<_Body> createState() => _BodyState();
}

class _BodyState extends ConsumerState<_Body> {
  /// 바꾸는 중인 거래 상태. 서버가 받기 전에도 고른 칸이 옮겨 가게 한다.
  SaleStatus? _changing;

  Future<void> _change(SaleStatus status) async {
    if (_changing != null || status == widget.detail.item.status) return;
    final id = widget.detail.item.id;
    setState(() => _changing = status);
    final changed = await attempt(context, () => ref.read(marketRepositoryProvider).setStatus(id, status));
    if (!mounted) return;
    if (changed) {
      showNotice(context, '거래 상태를 바꿨어요: ${status.label}');
      ref.invalidate(marketListProvider);
      try {
        ref.invalidate(marketDetailProvider(id));
        await ref.read(marketDetailProvider(id).future);
      } catch (error) {
        if (mounted) showErrorNotice(context, errorMessageOf(error));
      }
    }
    if (mounted) setState(() => _changing = null);
  }

  void _leave() {
    ref.invalidate(marketListProvider);
    context.canPop() ? context.pop() : context.go('/market');
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final MarketDetail(:item, :content, :mine, :images) = widget.detail;
    final facts = [
      if (item.course.isNotEmpty) ('과목', item.course),
      ('책 상태', item.condition.label),
      ('만날 곳', item.place),
      ('판매자', '${item.author} · ${agoText(item.createdAt)}'),
    ];
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.all(AppSpace.s20),
      children: [
        if (images.isNotEmpty) ...[
          SizedBox(
            height: _photoSize,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: images.length,
              separatorBuilder: (_, _) => const SizedBox(width: AppSpace.s8),
              itemBuilder: (_, index) => _Photo(url: images[index].url, label: '${item.title} 사진 ${index + 1}'),
            ),
          ),
          const SizedBox(height: AppSpace.s20),
        ],
        Row(
          children: [
            StateLabel(item.status.label, active: item.status == SaleStatus.onSale),
            const Spacer(),
            ContentMenu(
              target: CommunityTarget.post,
              id: item.id,
              mine: mine,
              anonymous: false,
              onEdit: () => context.push('/market/${item.id}/edit'),
              onDelete: () => ref.read(marketRepositoryProvider).delete(item.id),
              onGone: _leave,
            ),
          ],
        ),
        Text(keepWords(item.title), style: textTheme.headlineSmall),
        Text(priceText(item.price), style: textTheme.headlineMedium),
        const SizedBox(height: AppSpace.s16),
        for (final (name, value) in facts) ...[
          const Divider(),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpace.s12,
              children: [
                SizedBox(
                  width: MediaQuery.textScalerOf(context).scale(72),
                  child: Text(name, style: textTheme.bodyMedium),
                ),
                Expanded(child: Text(value, style: textTheme.bodyLarge)),
              ],
            ),
          ),
        ],
        const Divider(),
        const SizedBox(height: AppSpace.s16),
        Text(content, style: textTheme.bodyLarge),
        const SizedBox(height: AppSpace.s24),
        if (mine) ...[
          Text('거래 상태', style: textTheme.titleLarge),
          const SizedBox(height: AppSpace.s8),
          Wrap(
            spacing: AppSpace.s8,
            runSpacing: AppSpace.s8,
            children: [
              for (final status in SaleStatus.values)
                AppChip(
                  label: status.label,
                  selected: (_changing ?? item.status) == status,
                  onTap: () => _change(status),
                ),
            ],
          ),
        ] else
          DecoratedBox(
            decoration: BoxDecoration(
              color: context.colors.bgNeutralWeak,
              borderRadius: BorderRadius.circular(AppRadius.r3),
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpace.s16),
              child: Text(
                keepWords('사고 싶으면 댓글로 물어보세요. 전화번호나 계좌번호는 댓글에 적지 말고, 만나서 책을 확인한 뒤 거래하세요.'),
                style: textTheme.bodyMedium,
              ),
            ),
          ),
        const SizedBox(height: AppSpace.s28),
        CommentList(postId: item.id),
      ],
    );
  }
}

/// 책 사진. 누르면 크게 보고 손가락으로 늘려 본다.
class _Photo extends StatelessWidget {
  const _Photo({required this.url, required this.label});

  final String url;
  final String label;

  void _open(BuildContext context) => showDialog<void>(
    context: context,
    builder: (context) => Dialog.fullscreen(
      backgroundColor: Colors.black,
      child: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: InteractiveViewer(
                child: Image.network(url, fit: BoxFit.contain, semanticLabel: label),
              ),
            ),
            Positioned(
              top: AppSpace.s8,
              right: AppSpace.s8,
              child: CloseButton(color: AppColors.onSolid, onPressed: () => Navigator.pop(context)),
            ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: GestureDetector(
      onTap: () => _open(context),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.r4),
        child: Container(
          width: _photoSize,
          color: context.colors.bgNeutralWeak,
          child: Image.network(url, fit: BoxFit.cover, errorBuilder: (_, _, _) => const SizedBox.shrink()),
        ),
      ),
    ),
  );
}
