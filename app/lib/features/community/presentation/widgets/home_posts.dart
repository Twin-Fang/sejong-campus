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

/// 첫 화면의 글: 큰 글 하나, 인기 글이나 새 글, 글이 적을 때의 글쓰기 안내.
class CommunityPosts extends ConsumerWidget {
  const CommunityPosts({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => HomePart(
    value: ref.watch(homePostsProvider),
    onRetry: () => ref.invalidate(homePostsProvider),
    errorText: '글을 불러오지 못했어요',
    builder: (found) => found == null ? const SizedBox.shrink() : _content(context, found),
  );

  Widget _content(BuildContext context, HomePosts found) {
    // 장터 글은 아래의 장터 구역에 있다
    bool isTalk(PostSummary post) => post.boardId != marketBoardId;
    final popular = found.isPopular ? found.posts.where(isTalk).toList() : const <PostSummary>[];
    final recent = found.recent.where(isTalk).toList();
    final top = popular.isEmpty ? recent.take(1).toList() : popular;
    final topIds = {for (final post in top) post.id};
    final rest = recent.where((post) => !topIds.contains(post.id)).toList();
    final isFew = top.length + rest.length < _recentCount;
    final parts = [
      if (top.isNotEmpty)
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PostHero(post: top.first, label: popular.isEmpty ? '새 글' : '이번 주 인기 글'),
            for (final (index, post) in top.indexed.skip(1))
              Padding(
                padding: homeSide,
                child: PostLine(post: post, trailing: '좋아요 ${post.likeCount}', rank: index + 1),
              ),
            // 새 글이 큰 자리에 있으면 나머지 새 글은 제목 없이 잇는다
            if (popular.isEmpty) _rows(rest) else const SizedBox(height: AppSpace.s12),
          ],
        ),
      if (popular.isNotEmpty && rest.isNotEmpty)
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            HomePartTitle(title: '새 글', onTap: () => context.go(CommunityTab.boards.path)),
            _rows(rest),
          ],
        ),
      if (isFew) const _Start(),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, part) in parts.indexed) ...[if (index > 0) const SectionGap(), part],
      ],
    );
  }

  Widget _rows(List<PostSummary> posts) => Padding(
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
