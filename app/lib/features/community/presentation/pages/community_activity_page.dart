import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/student_value.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_line_tabs.dart';
import '../../../../core/widgets/appear.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/refetch_on_return.dart';
import '../../../gather/presentation/providers/gather_data_providers.dart';
import '../../../gather/presentation/widgets/my_gatherings.dart';
import '../../domain/entities/post.dart';
import '../providers/community_data_providers.dart';
import '../widgets/community_gate.dart';
import '../widgets/community_notifications.dart';
import '../widgets/pending_view.dart';
import '../widgets/post_row.dart';

enum ActivityTab {
  alerts,
  posts,
  scraps,
  gather;

  /// 주소의 tab. 모르는 값이면 알림이다.
  static ActivityTab of(String? name) => values.asNameMap()[name] ?? alerts;
}

/// 커뮤니티의 내 활동: 알림, 내가 쓴 글, 스크랩한 글, 같이 하기에 올리고 참여한 글. [tab]은 처음 보일 것이다.
class CommunityActivityPage extends ConsumerWidget {
  const CommunityActivityPage({super.key, this.tab = ActivityTab.alerts});

  final ActivityTab tab;

  @override
  Widget build(BuildContext context, WidgetRef ref) => RefetchOnReturn(
    path: '/community/activity',
    onReturn: () {
      ref.invalidate(communityHeadProvider);
      ref.invalidate(notificationsProvider);
      ref.invalidate(myPostsProvider);
      ref.invalidate(scrapsProvider);
      ref.invalidate(myGatheringsProvider);
      ref.invalidate(joinedGatheringsProvider);
    },
    child: BackScaffold(
      title: '내 활동',
      body: CommunityGate(builder: (_) => _Activity(tab: tab)),
    ),
  );
}

class _Activity extends ConsumerStatefulWidget {
  const _Activity({required this.tab});

  final ActivityTab tab;

  @override
  ConsumerState<_Activity> createState() => _ActivityState();
}

class _ActivityState extends ConsumerState<_Activity> {
  late ActivityTab _tab = widget.tab;

  @override
  Widget build(BuildContext context) {
    final unread = ref.watch(communityHeadProvider).value?.unread ?? 0;
    // 옮겨 갔다가 돌아와도 보던 자리가 남게 안 보이는 쪽도 받아 둔다
    ref.watch(notificationsProvider);
    ref.watch(myPostsProvider);
    ref.watch(scrapsProvider);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
          child: AppLineTabs(
            options: [
              (ActivityTab.alerts, unread > 0 ? '알림 $unread' : '알림'),
              const (ActivityTab.posts, '내가 쓴 글'),
              const (ActivityTab.scraps, '스크랩'),
              const (ActivityTab.gather, '같이 하기'),
            ],
            selected: _tab,
            onSelect: (tab) => setState(() => _tab = tab),
          ),
        ),
        Expanded(
          child: switch (_tab) {
            ActivityTab.alerts => const CommunityNotifications(),
            ActivityTab.posts => _Posts(provider: myPostsProvider, empty: '첫 글을 써 보세요.'),
            ActivityTab.scraps => _Posts(
              key: const PageStorageKey('scraps'),
              provider: scrapsProvider,
              empty: '다시 보고 싶은 글을 스크랩해 보세요.',
            ),
            ActivityTab.gather => const MyGatherings(),
          },
        ),
      ],
    );
  }
}

class _Posts extends ConsumerWidget {
  const _Posts({super.key, required this.provider, required this.empty});

  final AsyncNotifierProvider<StudentValueNotifier<List<PostSummary>>, List<PostSummary>?> provider;
  final String empty;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(provider);
    final posts = async.value;
    if (posts == null) {
      return PendingView(async: async, failed: '글을 불러오지 못했어요', onRetry: () => ref.invalidate(provider));
    }
    if (posts.isEmpty) return MessageView(message: empty);
    return Appear(
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s24),
        itemCount: posts.length,
        itemBuilder: (_, index) => PostRow(post: posts[index]),
      ),
    );
  }
}
