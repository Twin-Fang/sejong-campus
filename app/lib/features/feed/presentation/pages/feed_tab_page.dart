import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_refresh_view.dart';
import '../../../../core/widgets/empty_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../domain/entities/feed_post.dart';
import '../feed_labels.dart';
import '../providers/feed_data_providers.dart';
import '../providers/upload_provider.dart';
import '../start_upload.dart';
import '../widgets/feed_post_card.dart';
import '../widgets/list_tail.dart';
import '../widgets/story_row.dart';
import '../widgets/upload_banner.dart';

/// 커뮤니티의 피드 탭. 스토리와 피드는 따로 받고 따로 실패한다.
class FeedTabPage extends ConsumerWidget {
  const FeedTabPage({super.key});

  Future<void> _refresh(BuildContext context, WidgetRef ref) async {
    ref.invalidate(storiesProvider);
    try {
      await Future.wait([ref.read(feedListProvider(feedQuery).notifier).refresh(), ref.read(storiesProvider.future)]);
    } catch (error) {
      if (context.mounted) showErrorNotice(context, errorMessageOf(error));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(feedListProvider(feedQuery));
    final list = async.isReloading ? null : async.value;
    final all = ref.watch(feedPostsProvider);
    final posts = [for (final id in list?.ids ?? const <String>[]) ?all[id]];
    final isUploading = ref.watch(uploadProvider(false)) != null;
    return AppRefreshView(
      onRefresh: () => _refresh(context, ref),
      slivers: [
        const SliverToBoxAdapter(child: StoryRow()),
        const SliverToBoxAdapter(child: UploadBanner()),
        if (list == null && async.hasError && !async.isLoading)
          SliverToBoxAdapter(
            child: EmptyView(
              icon: alertPath,
              title: '피드를 불러오지 못했어요',
              message: errorMessageOf(async.error!),
              actionLabel: '다시 시도하기',
              onAction: () => ref.invalidate(feedListProvider(feedQuery)),
            ),
          )
        else if (list == null)
          const SliverToBoxAdapter(child: FeedPostSkeleton())
        else if (posts.isEmpty && list.nextCursor == null)
          SliverToBoxAdapter(
            child: isUploading
                ? null
                : EmptyView(
                    icon: photoPath,
                    title: '첫 사진을 올려 보세요',
                    message: '학교에서 본 풍경이나 오늘 먹은 점심도 좋아요.',
                    actionLabel: '사진 올리기',
                    onAction: () => startUpload(context, ref, story: false),
                  ),
          )
        else
          SliverList.builder(
            itemCount: posts.length + (list.nextCursor == null ? 0 : 1),
            itemBuilder: (_, index) {
              if (index == posts.length) return ListTail(query: feedQuery, cursor: list.nextCursor!);
              final post = posts[index];
              return Column(
                key: ValueKey(post.id),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (index > 0) const SectionGap(),
                  FeedPostCard(post: post, onGone: () {}),
                ],
              );
            },
          ),
        // 떠 있는 하단 메뉴에 가리지 않게 끝을 비운다
        SliverToBoxAdapter(child: SizedBox(height: AppSpace.s20 + MediaQuery.paddingOf(context).bottom)),
      ],
    );
  }
}

/// 사진 글 하나의 자리.
class FeedPostSkeleton extends StatelessWidget {
  const FeedPostSkeleton({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    label: '불러오고 있어요',
    child: Column(
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s12),
          child: Row(
            spacing: AppSpace.s12,
            children: [
              Skeleton(width: 36, height: 36, radius: 9),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpace.s6,
                children: [Skeleton(width: 72, height: 14), Skeleton(width: 130, height: 12)],
              ),
            ],
          ),
        ),
        AspectRatio(aspectRatio: FeedRatio.portrait.value, child: const Skeleton(radius: 0)),
      ],
    ),
  );
}
