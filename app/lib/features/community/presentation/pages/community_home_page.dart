import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/network/dio_provider.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_refresh_view.dart';
import '../../../../router/locations.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../club/presentation/providers/club_data_providers.dart';
import '../../../event/event_providers.dart';
import '../../../event/presentation/widgets/community_events.dart';
import '../../../feed/presentation/providers/feed_data_providers.dart';
import '../../../feed/presentation/widgets/story_row.dart';
import '../../../gather/presentation/providers/gather_data_providers.dart';
import '../../../intro/presentation/widgets/guest_view.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../../review/presentation/providers/review_data_providers.dart';
import '../community_tab.dart';
import '../providers/community_data_providers.dart';
import '../widgets/home_clubs.dart';
import '../widgets/home_gather.dart';
import '../widgets/home_market.dart';
import '../widgets/home_part.dart';
import '../widgets/home_photos.dart';
import '../widgets/home_posts.dart';

/// 커뮤니티의 첫 화면. 스토리와 새 사진, 게시판과 인기 글, 최근 강의평, 같이 하기, 행사, 동아리, 장터의 새 소식을 모아 보이고 그곳으로 들어가는 입구다.
/// 글과 장터는 로그인하고 이용에 동의해야 보이고, 동아리는 언제나 보인다.
class CommunityHomePage extends ConsumerWidget {
  const CommunityHomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loggedIn = ref.watch(sessionTokenProvider) != null;
    final consented = ref.watch(consentedProvider);
    final me = ref.watch(meProvider);
    final isLocked = loggedIn && !me.isReloading && me.value?.communityConsented == false;
    return AppRefreshView.list(
      onRefresh: () async {
        refreshCommunityHome(ref);
        // 실패하면 보던 것을 그대로 둔다
        await Future.wait([
          for (final future in [
            ref.read(clubListProvider.future),
            if (loggedIn) ref.read(eventsProvider.future),
            if (consented) ...[
              ref.read(homePostsProvider.future),
              ref.read(recentPostsProvider.future),
              ref.read(recentReviewsProvider.future),
              ref.read(storiesProvider.future),
              ref.read(feedListProvider(feedQuery).notifier).refresh(),
              ref.read(homeGatheringsProvider.future),
              ref.read(communityMarketProvider.future),
            ],
          ])
            future.then((_) {}, onError: (_) {}),
        ]);
      },
      // 떠 있는 하단 메뉴에 가리지 않게 끝을 비운다
      padding: EdgeInsets.only(bottom: AppSpace.s20 + MediaQuery.paddingOf(context).bottom),
      children: [
        if (loggedIn) const _Top() else const _Welcome(),
        if (consented) ...const [SectionGap(), CommunityGather()],
        if (loggedIn) ...const [SectionGap(), CommunityEvents()],
        const SectionGap(),
        CommunityClubs(guest: !loggedIn),
        if (consented) ...const [SectionGap(), CommunityMarket()],
        if (isLocked) ...const [SectionGap(), LockedMarket()],
      ],
    );
  }
}

/// 첫 화면에 보이는 것을 모두 다시 받는다. 머리줄의 새 알림 점도 바뀐다.
void refreshCommunityHome(WidgetRef ref) {
  ref
    ..invalidate(homePostsProvider)
    ..invalidate(recentPostsProvider)
    ..invalidate(recentReviewsProvider)
    ..invalidate(storiesProvider)
    ..invalidate(communityHeadProvider)
    ..invalidate(homeGatheringsProvider)
    ..invalidate(clubListProvider)
    ..invalidate(eventsProvider)
    ..invalidate(communityMarketProvider);
}

class _Welcome extends StatelessWidget {
  const _Welcome();

  @override
  Widget build(BuildContext context) => _Invite(
    title: GuestTab.community.title,
    message: GuestTab.community.message,
    label: '로그인하고 시작하기',
    onPressed: () => context.push(loginLocation()),
  );
}

/// 로그인한 학생의 맨 위. 이용에 동의하기 전에는 글을 받을 수 없어 동의하러 가게 한다.
class _Top extends ConsumerWidget {
  const _Top();

  @override
  Widget build(BuildContext context, WidgetRef ref) => HomePart(
    value: ref.watch(meProvider),
    onRetry: () => ref.invalidate(meProvider),
    builder: (me) => me?.communityConsented ?? false
        ? const Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [StoryRow(), HomePhotos(), CommunityPosts()],
          )
        : _Invite(
            title: '세종대 학생만 쓰는 커뮤니티예요',
            message: '이용 규칙에 동의하면 글을 읽고 쓸 수 있어요.',
            label: '이용 규칙 보기',
            onPressed: () => context.go(CommunityTab.boards.path),
          ),
  );
}

class _Invite extends StatelessWidget {
  const _Invite({required this.title, required this.message, required this.label, required this.onPressed});

  final String title;
  final String message;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(keepWords(title), style: textTheme.headlineMedium),
          const SizedBox(height: AppSpace.s8),
          Text(keepWords(message), style: textTheme.bodyMedium),
          const SizedBox(height: AppSpace.s20),
          AppButton(label: label, onPressed: onPressed),
        ],
      ),
    );
  }
}
