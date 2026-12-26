import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/links/open_link.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/section_failed.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../domain/entities/feed_post.dart';
import '../feed_labels.dart';
import '../providers/feed_data_providers.dart';
import 'feed_photo.dart';
import 'list_tail.dart';

const _delegate = SliverGridDelegateWithFixedCrossAxisCount(
  crossAxisCount: 3,
  mainAxisSpacing: AppSpace.s2,
  crossAxisSpacing: AppSpace.s2,
);

/// 세 칸씩 모아 보는 사진. 누르면 글이 열린다.
class PhotoGrid extends ConsumerWidget {
  const PhotoGrid({super.key, required this.query, required this.behind, required this.empty});

  final FeedQuery query;

  /// 이 사진들이 놓인 프로필의 주소. 커뮤니티 밖에서 열면 사진의 뒤에 둔다.
  final String behind;
  final Widget empty;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(feedListProvider(query));
    final list = async.isReloading ? null : async.value;
    if (list == null) {
      if (async.hasError && !async.isLoading) {
        return SliverPadding(
          padding: const EdgeInsets.all(AppSpace.s20),
          sliver: SliverToBoxAdapter(
            child: SectionFailed(
              '사진을 불러오지 못했어요. ${errorMessageOf(async.error!)}',
              onRetry: () => ref.invalidate(feedListProvider(query)),
            ),
          ),
        );
      }
      return SliverGrid.count(
        crossAxisCount: 3,
        mainAxisSpacing: AppSpace.s2,
        crossAxisSpacing: AppSpace.s2,
        children: [for (var index = 0; index < 6; index++) const Skeleton(height: double.infinity, radius: 0)],
      );
    }
    final all = ref.watch(feedPostsProvider);
    final posts = [
      for (final id in list.ids)
        // 저장을 푼 사진은 다시 받기 전에도 빠진다
        if (all[id] case final post? when query != savedQuery || post.saved) post,
    ];
    if (posts.isEmpty && list.nextCursor == null) return SliverToBoxAdapter(child: empty);
    return SliverMainAxisGroup(
      slivers: [
        SliverGrid.builder(
          gridDelegate: _delegate,
          itemCount: posts.length,
          itemBuilder: (_, index) => _Cell(posts[index], behind: behind),
        ),
        if (list.nextCursor case final cursor?)
          SliverToBoxAdapter(
            child: ListTail(query: query, cursor: cursor),
          ),
      ],
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell(this.post, {required this.behind});

  final FeedPost post;
  final String behind;

  @override
  Widget build(BuildContext context) {
    void open() => openScreen(GoRouter.of(context), '/community/feed/${post.id}', behind: behind);
    Widget mark(String path) => DecoratedBox(
      // 밝은 사진에서도 보이게 뒤를 어둡게 번진다
      decoration: const BoxDecoration(boxShadow: [BoxShadow(color: Color(0x66000000), blurRadius: 10)]),
      child: LineIcon(path, size: 20, color: AppColors.onSolid, strokeWidth: 2.3),
    );
    return Semantics(
      button: true,
      label: [
        '${authorLabel(post.author)}의 사진 ${post.photos.length}장',
        if (post.audience == FeedAudience.friends) post.audience.label,
      ].join(', '),
      excludeSemantics: true,
      onTap: open,
      child: GestureDetector(
        onTap: open,
        child: Stack(
          fit: StackFit.expand,
          children: [
            FeedPhoto(post.photos.first, label: '', small: true),
            if (post.photos.length > 1) Positioned(top: AppSpace.s8, right: AppSpace.s8, child: mark(layersPath)),
            if (post.audience == FeedAudience.friends)
              Positioned(top: AppSpace.s8, left: AppSpace.s8, child: mark(peoplePath)),
          ],
        ),
      ),
    );
  }
}
