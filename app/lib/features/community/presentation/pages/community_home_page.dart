import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/network/dio_provider.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_row.dart';
import '../../../../router/locations.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../intro/presentation/widgets/guest_view.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../../notice/presentation/widgets/loadable.dart';
import '../community_tab.dart';
import '../providers/community_data_providers.dart';
import '../widgets/post_row.dart';

/// 커뮤니티의 첫 화면. 인기 글이나 새 글을 보이고, 동아리와 장터로 들어가는 입구다.
class CommunityHomePage extends ConsumerWidget {
  const CommunityHomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loggedIn = ref.watch(sessionTokenProvider) != null;
    return RefreshIndicator(
      onRefresh: () {
        // 하단 메뉴의 새 알림 점
        ref.invalidate(communityHeadProvider);
        // 실패하면 보던 글을 그대로 둔다
        return ref.refresh(homePostsProvider.future).then((_) {}, onError: (_) {});
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        // 떠 있는 하단 메뉴에 가리지 않게 끝을 비운다
        padding: EdgeInsets.only(bottom: AppSpace.s20 + MediaQuery.paddingOf(context).bottom),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s20),
            child: loggedIn ? const _Top() : const _Welcome(),
          ),
          const SectionGap(),
          const SizedBox(height: AppSpace.s8),
          AppRow(
            icon: 'assets/icons/clubs.svg',
            label: '동아리',
            description: '모집 소식을 보고 마음에 드는 곳을 저장해요',
            onTap: () => context.push('/clubs'),
          ),
          if (loggedIn)
            AppRow(
              icon: 'assets/icons/market.svg',
              label: '장터',
              description: '학생끼리 사고팔고 같이 사고 같이 먹어요',
              onTap: () => context.push('/market'),
            ),
        ],
      ),
    );
  }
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
  Widget build(BuildContext context, WidgetRef ref) => Loadable(
    value: ref.watch(meProvider),
    onRetry: () => ref.invalidate(meProvider),
    builder: (me) => me?.communityConsented ?? false
        ? const _Posts()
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(keepWords(title), style: textTheme.headlineMedium),
        const SizedBox(height: AppSpace.s8),
        Text(keepWords(message), style: textTheme.bodyMedium),
        const SizedBox(height: AppSpace.s20),
        AppButton(label: label, onPressed: onPressed),
      ],
    );
  }
}

class _Posts extends ConsumerWidget {
  const _Posts();

  @override
  Widget build(BuildContext context, WidgetRef ref) => Loadable(
    value: ref.watch(homePostsProvider),
    onRetry: () => ref.invalidate(homePostsProvider),
    builder: (found) {
      final textTheme = Theme.of(context).textTheme;
      final posts = found?.posts ?? const [];
      final isPopular = found?.isPopular ?? false;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(header: true, child: Text(isPopular ? '인기 글' : '새 글', style: textTheme.titleLarge)),
          const SizedBox(height: AppSpace.s4),
          if (posts.isEmpty) Text('첫 글을 써 보세요.', style: textTheme.bodyMedium),
          for (final (index, post) in posts.indexed)
            PostLine(
              post: post,
              trailing: isPopular ? '좋아요 ${post.likeCount}' : post.boardName,
              rank: isPopular ? index + 1 : null,
            ),
          AppLinkButton(label: '게시판 보기', arrow: true, onPressed: () => context.go(CommunityTab.boards.path)),
        ],
      );
    },
  );
}
