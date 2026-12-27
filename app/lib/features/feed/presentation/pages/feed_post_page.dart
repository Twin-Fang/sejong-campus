import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_refresh_view.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/solid_scenes.dart';
import '../../../community/presentation/community_tab.dart';
import '../../../community/presentation/widgets/community_gate.dart';
import '../providers/feed_data_providers.dart';
import '../widgets/feed_post_card.dart';
import 'feed_tab_page.dart';

/// 사진 글 하나. 알림과 프로필에서 연다.
class FeedPostPage extends StatelessWidget {
  const FeedPostPage({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context) => BackScaffold(
    title: '게시물',
    // 링크는 글의 보내기 판에서 보낸다
    canShare: false,
    body: CommunityGate(builder: (_) => _Post(id)),
  );
}

class _Post extends ConsumerWidget {
  const _Post(this.id);

  final String id;

  Future<void> _refresh(BuildContext context, WidgetRef ref) async {
    ref.invalidate(feedPostProvider(id));
    try {
      await ref.read(feedPostProvider(id).future);
    } catch (error) {
      if (context.mounted) showErrorNotice(context, errorMessageOf(error));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(feedPostProvider(id));
    final post = ref.watch(feedPostsProvider.select((posts) => posts[id]));
    final error = async.isLoading ? null : async.error;
    // 주소가 글 번호 모양이 아니면 400, 지웠거나 볼 수 없는 글이면 404다. 앞에서 받은 것이 있어도 보이지 않는다
    final isGone = error is AppException && (error.statusCode == 404 || error.statusCode == 400);
    if (isGone || (post == null && async.hasValue && !async.isLoading)) {
      return MessageView(
        scene: SolidScene.lost,
        title: '사진을 찾지 못했어요',
        message: '지웠거나 볼 수 없는 사진이에요.',
        actionLabel: '피드로 가기',
        onAction: () => context.go(CommunityTab.feed.path),
      );
    }
    if (post == null) {
      return error == null
          ? const SingleChildScrollView(child: FeedPostSkeleton())
          : MessageView.error(error, title: '사진을 불러오지 못했어요', onRetry: () => ref.invalidate(feedPostProvider(id)));
    }
    return AppRefreshView(
      onRefresh: () => _refresh(context, ref),
      slivers: [
        SliverToBoxAdapter(
          child: FeedPostCard(
            post: post,
            folded: false,
            onGone: () => context.canPop() ? context.pop() : context.go(CommunityTab.feed.path),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: AppSpace.s20)),
      ],
    );
  }
}
