import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/network/dio_provider.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/section_failed.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../community/presentation/providers/community_data_providers.dart';
import '../../../community/presentation/widgets/post_row.dart';
import '../../../notice/presentation/widgets/loadable.dart';
import 'home_section.dart';

/// 커뮤니티의 인기 글이나 최근 글. 로그인하고 이용에 동의한 학생에게만 글을 받아 보이고, 아니면 안내만 한다.
class CommunitySection extends ConsumerWidget {
  const CommunitySection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final student = ref.watch(sessionTokenProvider) == null ? null : ref.watch(meProvider);
    final me = student == null || student.isReloading ? null : student.value;
    final consented = me?.communityConsented ?? false;
    return HomeSection(
      title: '커뮤니티',
      linkLabel: consented ? '모두 보기' : '커뮤니티 가기',
      onLink: () => context.go('/community'),
      child: consented
          ? const _Posts()
          : me == null && (student?.isLoading ?? false)
          ? const Skeleton()
          : me == null && (student?.hasError ?? false)
          ? SectionFailed(
              '커뮤니티 글을 불러오지 못했어요. ${errorMessageOf(student!.error!)}',
              onRetry: () => ref.invalidate(meProvider),
            )
          : SectionNote(keepWords('세종대 학생끼리 묻고 이야기하는 곳이에요. 이름을 얼마나 보여 줄지 글마다 골라요.')),
    );
  }
}

class _Posts extends ConsumerWidget {
  const _Posts();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Loadable(
      value: ref.watch(homePostsProvider),
      onRetry: () => ref.invalidate(homePostsProvider),
      builder: (found) {
        final posts = found?.posts ?? const [];
        if (posts.isEmpty) return const SectionNote('첫 글을 써 보세요.');
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionNote(found!.isPopular ? '인기 글' : '최근 글'),
            for (final post in posts) PostLine(post: post, trailing: post.boardName),
          ],
        );
      },
    );
  }
}
