import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/image_viewer.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/section_failed.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../community/presentation/widgets/choice_sheet.dart';
import '../../../community/presentation/widgets/content_menu.dart' show askReport, morePath;
import '../../../community/presentation/widgets/load_more_button.dart';
import '../../../feed/presentation/providers/feed_data_providers.dart' show feedPhotoProvider;
import '../../../me/presentation/widgets/detail_layout.dart' show currentOf;
import '../../domain/entities/shop.dart';
import '../../shop_providers.dart';
import '../providers/shop_data_providers.dart';
import '../shop_labels.dart';
import 'shop_detail.dart';
import 'shop_parts.dart';

const _shotSize = 120.0;

enum _Action {
  edit('고치기'),
  delete('지우기'),
  report('신고하기'),
  block('이 학생 차단하기');

  const _Action(this.label);

  final String label;
}

/// 한 줄 평 하나. 추천받는 중인 요청에 쓴 것은 고칠 수 없고, 지우면 요청도 그만둔다.
class ReviewItem extends ConsumerWidget {
  const ReviewItem(this.review, {super.key, this.onEdit});

  final ShopReview review;
  final VoidCallback? onEdit;

  Future<void> _openMenu(BuildContext context, WidgetRef ref) async {
    final repository = ref.read(shopRepositoryProvider);
    final container = ProviderScope.containerOf(context);
    final action = await showChoiceSheet(
      context,
      title: '무엇을 할까요?',
      choices: [
        for (final action
            in review.isMine
                ? [if (onEdit != null && !review.isRequested) _Action.edit, _Action.delete]
                : const [_Action.report, _Action.block])
          (value: action, label: action.label, detail: null),
      ],
    );
    if (action == null || !context.mounted) return;
    switch (action) {
      case _Action.edit:
        onEdit!();
      case _Action.report:
        await askReport(context, (reason) => repository.reportReview(review.id, reason));
      case _Action.delete:
        final confirmed = await showConfirmDialog(
          context,
          title: '이 한 줄을 지울까요?',
          message: review.isRequested ? '맛집으로 추천받기도 그만두고, 받은 추천이 사라져요. 되돌릴 수 없어요.' : '사진도 함께 지워요. 되돌릴 수 없어요.',
          confirmLabel: '지우기',
        );
        if (!confirmed || !context.mounted) return;
        if (!await attempt(context, () => repository.deleteReview(review.id))) return;
        if (context.mounted) showNotice(context, '한 줄을 지웠어요');
        refreshShops(container);
      case _Action.block:
        final how = review.isAnonymous ? '익명으로 쓴' : '익명이 아닌 이름으로 쓴';
        final confirmed = await showConfirmDialog(
          context,
          title: '이 학생을 차단할까요?',
          message: '이 학생이 $how 글과 댓글이 보이지 않아요. 내 정보에서 언제든 풀 수 있어요.',
          confirmLabel: '차단하기',
        );
        if (!confirmed || !context.mounted) return;
        if (!await attempt(context, () => repository.blockReviewer(review.id))) return;
        if (context.mounted) showNotice(context, '차단했어요');
        // 그 학생의 다른 한 줄도 사라진다
        refreshShops(container);
    }
  }

  void _openPhoto(BuildContext context, WidgetRef ref, ShopPhoto photo) {
    final bytes = ref.read(feedPhotoProvider(photo.url)).value;
    if (bytes != null) showImageViewer(context, (name: '사진.jpg', contentType: 'image/jpeg', bytes: bytes));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s12, 0, AppSpace.s12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpace.s4,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpace.s8,
                  children: [
                    Text(review.author, style: textTheme.bodyMedium?.copyWith(fontWeight: AppFont.bold)),
                    Text(ago(review.createdAt), style: textTheme.bodyMedium),
                    if (review.isMine)
                      Text(
                        '내가 썼어요',
                        style: textTheme.bodyMedium?.copyWith(color: context.colors.fgBrand, fontWeight: AppFont.bold),
                      ),
                  ],
                ),
                if (review.hiddenReason case final reason?) ShopHiddenNote('세종캠퍼스에서 숨겼어요. 까닭: $reason'),
                Text(keepWords(review.content), style: textTheme.bodyLarge?.copyWith(fontWeight: AppFont.regular)),
                if (review.photos.isNotEmpty) _photos(context, ref),
                if (review.menu.isNotEmpty || review.moods.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpace.s4),
                    child: Wrap(
                      spacing: AppSpace.s6,
                      runSpacing: AppSpace.s6,
                      children: [
                        if (review.menu.isNotEmpty) _Mood('${review.menu} 추천'),
                        for (final mood in review.moods) _Mood(mood.label),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          IconButton(
            tooltip: '한 줄 더 보기',
            onPressed: () => _openMenu(context, ref),
            icon: LineIcon(morePath, size: 20, color: context.colors.fgSubtle),
          ),
          const SizedBox(width: AppSpace.s8),
        ],
      ),
    );
  }

  Widget _photos(BuildContext context, WidgetRef ref) => SizedBox(
    height: _shotSize + AppSpace.s8,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.only(top: AppSpace.s8),
      itemCount: review.photos.length,
      separatorBuilder: (_, _) => const SizedBox(width: AppSpace.s8),
      itemBuilder: (_, index) {
        final photo = review.photos[index];
        return Semantics(
          button: true,
          label: '사진 ${index + 1} 크게 보기',
          excludeSemantics: true,
          onTap: () => _openPhoto(context, ref, photo),
          child: GestureDetector(
            onTap: () => _openPhoto(context, ref, photo),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.r3),
              child: SizedBox.square(
                dimension: _shotSize,
                child: ShopPhotoImage(photo, label: ''),
              ),
            ),
          ),
        );
      },
    ),
  );
}

/// 누르지 않는 작은 표시. 고르는 칩과 헷갈리지 않게 테두리가 없다.
class _Mood extends StatelessWidget {
  const _Mood(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.s10, vertical: AppSpace.s4),
    decoration: ShapeDecoration(color: context.colors.bgNeutralWeak, shape: const StadiumBorder()),
    child: Text(label, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: context.colors.fgMuted)),
  );
}

/// 학생들의 한 줄. 커뮤니티 이용에 동의한 학생만 본다.
class ShopReviews extends ConsumerWidget {
  const ShopReviews(this.shopId, {super.key});

  final String shopId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final meAsync = ref.watch(meProvider), me = currentOf(meAsync);
    final provider = shopReviewsProvider(shopId);
    final async = me != null && me.communityConsented ? ref.watch(provider) : null;
    final page = async == null ? null : currentOf(async);
    void write() => context.push('$nearbyPath/new?shop=$shopId');
    final wrote = page?.items.any((review) => review.isMine) ?? false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ShopSectionTitle('학생들의 한 줄', action: wrote ? null : '나도 쓰기', onAction: write),
        if (me != null && !me.communityConsented)
          _note('커뮤니티 이용 규칙에 동의하면 볼 수 있어요. “나도 쓰기”에서 규칙을 볼 수 있어요.')
        else if (page == null)
          Padding(
            padding: shopSide,
            child: switch (async ?? meAsync) {
              AsyncValue(isLoading: false, :final error?) => SectionFailed(
                '한 줄을 불러오지 못했어요. ${errorMessageOf(error)}',
                onRetry: () => async == null ? ref.invalidate(meProvider) : ref.invalidate(provider),
              ),
              _ => const Column(
                children: [
                  SkeletonRow(lines: [.5, .8]),
                  SkeletonRow(lines: [.4, .7]),
                ],
              ),
            },
          )
        else if (page.items.isEmpty)
          _note('가 봤다면 첫 한 줄을 써 보세요.')
        else ...[
          for (final (index, review) in page.items.indexed) ...[
            if (index > 0) const Divider(indent: AppSpace.s20, endIndent: AppSpace.s20),
            ReviewItem(review, onEdit: write),
          ],
          if (page.hasNext) LoadMoreButton(label: '한 줄 더 보기', onLoad: ref.read(provider.notifier).loadMore),
        ],
      ],
    );
  }

  Widget _note(String text) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s16),
    child: ShopHint(text),
  );
}
