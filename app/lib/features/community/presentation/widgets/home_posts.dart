import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/write_scaffold.dart' show penPath;
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../domain/entities/post.dart';
import '../community_tab.dart';
import '../providers/community_data_providers.dart';
import 'home_part.dart';
import 'post_row.dart';

// 새 글에 보이는 수. 글이 모두 합쳐 이보다 적으면 글쓰기를 권한다
const _recentCount = 4;

/// 첫 화면의 글: 큰 글 하나, 인기 글이나 새 글, 글이 적을 때의 글쓰기 안내. 인기 글과 새 글은 따로 받고 따로 실패한다.
class CommunityPosts extends ConsumerWidget {
  const CommunityPosts({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final popular = ref.watch(homePostsProvider);
    final recent = ref.watch(recentPostsProvider);
    void retryPopular() => ref.invalidate(homePostsProvider);
    void retryRecent() => ref.invalidate(recentPostsProvider);
    final noPopular = popular.hasError && !popular.hasValue;
    final noRecent = recent.hasError && !recent.hasValue;
    // 새 글이 놓일 자리는 인기 글이 있는지에 달려 있어 둘 다 답이 온 뒤에 그린다
    if (_isWaiting(popular) || _isWaiting(recent) || (noPopular && noRecent)) {
      return HomePart<Object?>(
        value: noPopular && noRecent ? popular : const AsyncLoading(),
        onRetry: () {
          retryPopular();
          retryRecent();
        },
        errorText: '글을 불러오지 못했어요',
        builder: (_) => const SizedBox.shrink(),
      );
    }
    final found = popular.value;
    final best = found != null && found.isPopular
        ? found.posts.where((post) => post.boardId != marketBoardId).toList()
        : const <PostSummary>[];
    final bestIds = {for (final post in best) post.id};
    final fresh = [...?recent.value?.where((post) => !bestIds.contains(post.id))];
    // 인기 글이 없으면 새 글이 큰 자리에 온다. 받지 못한 것이면 올리지 않고 그 자리에 안내를 둔다
    final isRaised = best.isEmpty && !noPopular;
    final parts = [
      if (!isRaised)
        HomePart(value: popular, onRetry: retryPopular, errorText: '인기 글을 불러오지 못했어요', builder: (_) => _Best(best)),
      if (noRecent || (!isRaised && fresh.isNotEmpty))
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            HomePartTitle(title: '새 글', onTap: () => context.go(CommunityTab.boards.path)),
            HomePart(value: recent, onRetry: retryRecent, errorText: '새 글을 불러오지 못했어요', builder: (_) => _Rows(fresh)),
          ],
        )
      else if (isRaised && fresh.isNotEmpty)
        HomePart(
          value: recent,
          onRetry: retryRecent,
          builder: (_) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            // 나머지 새 글은 제목 없이 바로 아래에 잇는다
            children: [
              PostHero(post: fresh.first, label: '새 글'),
              _Rows(fresh.skip(1)),
            ],
          ),
        ),
      if (!noRecent && best.length + fresh.length < _recentCount) const _Start(),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, part) in parts.indexed) ...[if (index > 0) const SectionGap(), part],
      ],
    );
  }

  bool _isWaiting(AsyncValue<Object?> value) => value.isReloading || (!value.hasValue && !value.hasError);
}

/// 인기 글. 1위는 크게, 나머지는 순위와 제목만 보인다.
class _Best extends StatelessWidget {
  const _Best(this.posts);

  final List<PostSummary> posts;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      PostHero(post: posts.first, label: '이번 주 인기 글'),
      for (final (index, post) in posts.indexed.skip(1))
        Padding(
          padding: homeSide,
          child: PostLine(post: post, trailing: '좋아요 ${post.likeCount}', rank: index + 1),
        ),
      const SizedBox(height: AppSpace.s12),
    ],
  );
}

class _Rows extends StatelessWidget {
  const _Rows(this.posts);

  final Iterable<PostSummary> posts;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s8),
    child: Column(
      children: [
        for (final (index, post) in posts.take(_recentCount).indexed) ...[
          if (index > 0) const Divider(),
          PostBrief(post: post),
        ],
      ],
    ),
  );
}

/// 글이 적을 때 앞의 게시판 두 곳에 글쓰기를 권한다.
class _Start extends ConsumerWidget {
  const _Start();

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const HomePartTitle(title: '이야기를 시작해 보세요'),
      HomePart(
        value: ref.watch(communityHeadProvider),
        onRetry: () => ref.invalidate(communityHeadProvider),
        errorText: '게시판을 불러오지 못했어요',
        builder: (head) => Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s8),
          child: Column(
            children: [
              for (final (index, board)
                  in (head?.boards ?? const <Board>[])
                      .where((board) => board.writable && board.space == universitySpace)
                      .take(2)
                      .indexed) ...[if (index > 0) const Divider(), _BoardLine(board)],
            ],
          ),
        ),
      ),
    ],
  );
}

class _BoardLine extends StatelessWidget {
  const _BoardLine(this.board);

  final Board board;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Semantics(
        button: true,
        hint: '글쓰기',
        child: InkWell(
          onTap: () => context.push('${Uri(path: '/community/write', queryParameters: {'board': board.id})}'),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
            child: Row(
              spacing: AppSpace.s12,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(board.name, style: textTheme.bodyLarge),
                      Text(keepWords(board.description), style: textTheme.bodyMedium?.copyWith(color: colors.fgSubtle)),
                    ],
                  ),
                ),
                LineIcon(penPath, size: 22, color: colors.fgSubtle),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
