import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/write_scaffold.dart' show penPath;
import '../../../home/presentation/widgets/home_section.dart' show usesLargeText;
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../../review/presentation/providers/review_data_providers.dart';
import '../../../review/presentation/widgets/recent_review_row.dart';
import '../../domain/entities/post.dart';
import '../community_tab.dart';
import '../community_text.dart';
import '../providers/community_data_providers.dart';
import 'home_part.dart';
import 'post_row.dart';

// 새 글이 모두 합쳐 이보다 적으면 글쓰기를 권한다
const _fewPosts = 4;

const _reviewCount = 3;

/// 첫 화면의 글: 게시판 바로 가기, 인기 글, 최근 강의평, 글이 적을 때의 글쓰기 안내. 따로 받고 따로 실패한다.
class CommunityPosts extends ConsumerWidget {
  const CommunityPosts({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final head = ref.watch(communityHeadProvider);
    final recent = ref.watch(recentPostsProvider);
    final popular = ref.watch(homePostsProvider);
    final reviews = ref.watch(recentReviewsProvider);
    final best = popular.value;
    final cards = [
      if (best != null && best.isPopular)
        for (final post in best.posts)
          if (!hasOwnPart(post.boardId)) PostCard(post: post),
    ];
    final parts = [
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HomePartTitle(title: '게시판', style: CommunityText.heading, onTap: () => context.go(CommunityTab.boards.path)),
          HomePart(
            // 새 글의 제목이 뒤늦게 끼어들지 않게 둘 다 답이 온 뒤에 그린다. 새 글을 받지 못해도 게시판은 보인다
            value: _isWaiting(recent) ? const AsyncLoading<CommunityHead?>() : head,
            onRetry: () => ref
              ..invalidate(communityHeadProvider)
              ..invalidate(recentPostsProvider),
            errorText: '게시판을 불러오지 못했어요',
            builder: (head) => _Boards(head?.boards ?? const [], recent.value ?? const []),
          ),
        ],
      ),
      if (popular.hasError || cards.isNotEmpty)
        _Cards(
          title: '이번 주 인기 글',
          value: popular,
          onRetry: () => ref.invalidate(homePostsProvider),
          errorText: '인기 글을 불러오지 못했어요',
          cards: cards,
        ),
      if (reviews.hasError || (reviews.value?.items.isNotEmpty ?? false))
        _Cards(
          title: '최근 강의평',
          onTap: () => context.push('/reviews'),
          value: reviews,
          onRetry: () => ref.invalidate(recentReviewsProvider),
          errorText: '최근 강의평을 불러오지 못했어요',
          cards: [...?reviews.value?.items.take(_reviewCount).map(RecentReviewCard.new)],
        ),
      if (recent.value case final posts? when !recent.isReloading && posts.length < _fewPosts) const _Start(),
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

/// 게시판마다 한 줄. 새 글의 제목이 옆에 붙고, 요즘 글이 없으면 게시판의 설명이 대신한다.
class _Boards extends StatelessWidget {
  const _Boards(this.boards, this.recent);

  final List<Board> boards;
  final List<PostSummary> recent;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpace.s12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final board in boards)
          if (board.space != null && !hasOwnForm(board.id)) _row(context, board),
      ],
    ),
  );

  Widget _row(BuildContext context, Board board) {
    // 글자가 크면 새 글이 한두 자만 남아 줄을 나눈다
    final isLarge = usesLargeText(context);
    final news = recent.where((post) => post.boardId == board.id).firstOrNull?.title ?? board.description;
    final children = [
      Text(board.name, style: CommunityText.rowTitle),
      if (isLarge)
        Text(keepWords(news), style: CommunityText.boardNews)
      else
        Expanded(
          child: Text(news, maxLines: 1, overflow: TextOverflow.ellipsis, style: CommunityText.boardNews),
        ),
    ];
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: () => context.go(boardLocation(board)),
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: homeSide + EdgeInsets.symmetric(vertical: isLarge ? AppSpace.s8 : 0),
            child: isLarge
                ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: children)
                : Row(spacing: AppSpace.s16, children: children),
          ),
        ),
      ),
    );
  }
}

/// 제목 아래에 카드를 쌓은 구역.
class _Cards extends StatelessWidget {
  const _Cards({
    required this.title,
    required this.value,
    required this.onRetry,
    required this.errorText,
    required this.cards,
    this.onTap,
  });

  final String title;
  final AsyncValue<Object?> value;
  final VoidCallback onRetry;
  final String errorText;
  final List<Widget> cards;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      HomePartTitle(title: title, style: CommunityText.heading, onTap: onTap),
      HomePart(
        value: value,
        onRetry: onRetry,
        errorText: errorText,
        builder: (_) => Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s4, AppSpace.s20, AppSpace.s20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: AppSpace.s10, children: cards),
        ),
      ),
    ],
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
