import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/refetch_on_return.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/write_scaffold.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../domain/entities/paged.dart';
import '../../domain/entities/post.dart';
import '../community_labels.dart';
import '../providers/community_data_providers.dart';
import '../widgets/load_more_button.dart';
import '../widgets/post_row.dart';

const _side = EdgeInsets.symmetric(horizontal: AppSpace.s20);

/// 커뮤니티의 게시판: 게시판 고르기, 인기 글, 최신 글이 차례로 있다. [searching]이면 찾기 칸이 나온다.
class CommunityFeed extends ConsumerStatefulWidget {
  const CommunityFeed({super.key, required this.searching});

  final bool searching;

  @override
  ConsumerState<CommunityFeed> createState() => _CommunityFeedState();
}

class _CommunityFeedState extends ConsumerState<CommunityFeed> {
  final _input = TextEditingController();
  String? _boardId;
  String _query = '';

  PostFilter get _filter => (boardId: _boardId, query: _query);

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    ref.invalidate(communityHeadProvider);
    final list = postListProvider(_filter);
    // 받지 못했던 목록은 처음부터 받고, 실패는 화면이 알린다
    if (ref.read(list).value == null) {
      ref.invalidate(list);
    } else {
      await attempt(context, ref.read(list.notifier).refresh);
    }
  }

  @override
  void didUpdateWidget(CommunityFeed oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.searching && !widget.searching) {
      _query = '';
      _input.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(communityHeadProvider, (_, next) {
      if (next.hasError && !next.isLoading) showErrorNotice(context, errorMessageOf(next.error!));
    });
    final head = ref.watch(communityHeadProvider).value;
    final popular = head?.popular ?? const [];
    final write = Uri(path: '/community/write', queryParameters: {'board': ?(hasOwnForm(_boardId) ? null : _boardId)});
    final writable = head?.boards.where((board) => board.id == _boardId).firstOrNull?.writable ?? true;
    return RefetchOnReturn(
      path: '/community',
      onReturn: _refresh,
      child: WriteScaffold(
        label: '글쓰기',
        onWrite: writable ? () => context.push('$write') : null,
        body: RefreshIndicator(
          onRefresh: _refresh,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverList.list(
                children: [
                  if (widget.searching)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s4, AppSpace.s20, AppSpace.s4),
                      child: AppTextField(
                        hint: '제목이나 내용으로 찾아보세요',
                        controller: _input,
                        textInputAction: TextInputAction.search,
                        autofocus: true,
                        onSubmitted: (text) => setState(() => _query = text.trim()),
                      ),
                    ),
                  _chips(head?.boards ?? const []),
                  if (!writable)
                    const Padding(padding: _side, child: MutedText('올해 입학한 학번만 글을 쓸 수 있어요. 댓글은 누구나 달 수 있어요.')),
                  if (popular.isNotEmpty && _boardId == null && _query.isEmpty) ...[
                    _Popular(posts: popular),
                    const SectionGap(),
                  ],
                ],
              ),
              SliverPadding(padding: _side, sliver: _posts()),
              // 글쓰기 버튼이 마지막 글을 가리지 않게 비운다
              SliverToBoxAdapter(child: SizedBox(height: writeButtonSpace + MediaQuery.paddingOf(context).bottom)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chips(List<Board> boards) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s12),
      child: Row(
        spacing: AppSpace.s8,
        children: [
          AppChip(label: '전체', selected: _boardId == null, onTap: () => setState(() => _boardId = null)),
          // 책 장터는 위쪽 탭에 있다
          for (final board in boards.where((board) => board.id != marketBoardId))
            AppChip(
              label: board.name,
              selected: board.id == _boardId,
              onTap: () => setState(() => _boardId = board.id),
            ),
        ],
      ),
    );
  }

  Widget _posts() {
    final provider = postListProvider(_filter);
    final async = ref.watch(provider);
    final Paged<PostSummary>? found = async.value;
    final muted = Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: AppFont.s16);
    if (found == null) {
      if (!async.hasError || async.isLoading) {
        return SliverList.list(children: const [_Loading(), _Loading(), _Loading()]);
      }
      return SliverList.list(
        children: [
          const SizedBox(height: AppSpace.s32),
          Text('글을 불러오지 못했어요\n${errorMessageOf(async.error!)}', style: muted),
          const SizedBox(height: AppSpace.s16),
          Align(
            alignment: Alignment.centerLeft,
            child: AppButton(label: '다시 시도하기', compact: true, neutral: true, onPressed: _refresh),
          ),
        ],
      );
    }
    if (found.items.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.s40),
          child: Text(_query.isEmpty ? '첫 글을 써 보세요.' : '맞는 글을 찾지 못했어요. 다른 낱말로 검색해 보세요.', style: muted),
        ),
      );
    }
    return SliverList.builder(
      itemCount: found.items.length + (found.hasMore ? 1 : 0),
      itemBuilder: (_, index) => index == found.items.length
          ? LoadMoreButton(label: '글 더 보기', onLoad: ref.read(provider.notifier).loadMore)
          : PostRow(post: found.items[index], showBoard: _boardId == null),
    );
  }
}

/// 인기 글. 순위와 제목, 좋아요 수만 한 줄씩 보인다.
class _Popular extends StatelessWidget {
  const _Popular({required this.posts});

  final List<PostSummary> posts;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s4, AppSpace.s20, AppSpace.s4),
          child: Text('인기 글', style: textTheme.bodyLarge?.copyWith(fontWeight: AppFont.extraBold)),
        ),
        for (final (index, post) in posts.indexed)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
            child: PostLine(post: post, trailing: '좋아요 ${post.likeCount}', rank: index + 1),
          ),
        const SizedBox(height: AppSpace.s14),
      ],
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: AppSpace.s20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpace.s10,
      children: [Skeleton(width: 200, height: 22), Skeleton(), Skeleton(width: 140)],
    ),
  );
}
