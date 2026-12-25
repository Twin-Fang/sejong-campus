import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_line_tabs.dart';
import '../../../../core/widgets/appear.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/refetch_on_return.dart';
import '../providers/community_data_providers.dart';
import '../widgets/community_gate.dart';
import '../widgets/community_notifications.dart';
import '../widgets/pending_view.dart';
import '../widgets/post_row.dart';

/// 커뮤니티의 내 활동: 알림과 내가 쓴 글.
class CommunityActivityPage extends ConsumerWidget {
  const CommunityActivityPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => RefetchOnReturn(
    path: '/community/activity',
    onReturn: () {
      ref.invalidate(communityHeadProvider);
      ref.invalidate(notificationsProvider);
      ref.invalidate(myPostsProvider);
    },
    child: BackScaffold(
      title: '내 활동',
      body: CommunityGate(builder: (_) => const _Activity()),
    ),
  );
}

class _Activity extends ConsumerStatefulWidget {
  const _Activity();

  @override
  ConsumerState<_Activity> createState() => _ActivityState();
}

class _ActivityState extends ConsumerState<_Activity> {
  bool _showsPosts = false;

  @override
  Widget build(BuildContext context) {
    final unread = ref.watch(communityHeadProvider).value?.unread ?? 0;
    // 옮겨 갔다가 돌아와도 보던 자리가 남게 안 보이는 쪽도 받아 둔다
    ref.watch(notificationsProvider);
    ref.watch(myPostsProvider);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
          child: AppLineTabs(
            options: [(false, unread > 0 ? '알림 $unread' : '알림'), (true, '내가 쓴 글')],
            selected: _showsPosts,
            onSelect: (showsPosts) => setState(() => _showsPosts = showsPosts),
          ),
        ),
        Expanded(child: _showsPosts ? const _MyPosts() : const CommunityNotifications()),
      ],
    );
  }
}

class _MyPosts extends ConsumerWidget {
  const _MyPosts();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(myPostsProvider);
    final posts = async.value;
    if (posts == null) {
      return PendingView(async: async, failed: '글을 불러오지 못했어요', onRetry: () => ref.invalidate(myPostsProvider));
    }
    if (posts.isEmpty) return const MessageView(message: '첫 글을 써 보세요.');
    return Appear(
      child: ListView.builder(
        key: const PageStorageKey('my-posts'),
        padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s24),
        itemCount: posts.length,
        itemBuilder: (_, index) => PostRow(post: posts[index]),
      ),
    );
  }
}
