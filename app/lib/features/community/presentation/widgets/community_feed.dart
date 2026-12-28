import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/app_line_tabs.dart';
import '../../../../core/widgets/app_refresh_view.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/refetch_on_return.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/write_scaffold.dart';
import '../../../../core/widgets/section_failed.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../../notice/presentation/widgets/loadable.dart';
import '../../domain/entities/paged.dart';
import '../../domain/entities/post.dart';
import '../community_labels.dart';
import '../providers/community_data_providers.dart';
import '../widgets/load_more_button.dart';
import '../widgets/post_row.dart';
import '../widgets/similar_posts.dart';

const _side = EdgeInsets.symmetric(horizontal: AppSpace.s20);

/// 커뮤니티의 게시판: 공간 고르기, 그 공간의 주제 고르기, 최신 글이 차례로 있다. [searching]이면 찾기 칸이 나온다.
class CommunityFeed extends ConsumerStatefulWidget {
  const CommunityFeed({super.key, required this.searching, this.space, this.boardId});

  final bool searching;

  /// 첫 화면에서 고르고 들어온 공간과 게시판.
  final String? space;
  final String? boardId;

  @override
  ConsumerState<CommunityFeed> createState() => _CommunityFeedState();
}

class _CommunityFeedState extends ConsumerState<CommunityFeed> {
  final _input = TextEditingController();
  // 둘 다 null이면 전체다
  late String? _space = widget.space;
  late String? _boardId = widget.boardId;
  String _query = '';

  PostFilter get _filter => (space: _space, boardId: _boardId, query: _query);

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    ref.invalidate(communityHeadProvider);
    ref.invalidate(similarPostsProvider);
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
    if (widget.boardId != null && widget.boardId != oldWidget.boardId) {
      _space = widget.space;
      _boardId = widget.boardId;
    }
    if (oldWidget.searching && !widget.searching) {
      _query = '';
      _input.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final head = ref.watch(communityHeadProvider);
    final topics = [...?head.value?.boards.where((board) => _space != null && board.space == _space)];
    final picked = topics.where((board) => board.id == _boardId).firstOrNull;
    final writable = picked?.writable ?? (topics.isEmpty || topics.any((board) => board.writable));
    final write = Uri(path: '/community/write', queryParameters: {'space': ?_space, 'board': ?_boardId});
    return RefetchOnReturn(
      path: '/community',
      onReturn: _refresh,
      child: WriteScaffold(
        label: '글쓰기',
        onWrite: writable ? () => context.push('$write') : null,
        body: AppRefreshView(
          onRefresh: _refresh,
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
                Padding(
                  padding: _side,
                  child: AppLineTabs(
                    options: const [(null, '전체'), ...spaces],
                    selected: _space,
                    onSelect: (space) => setState(() {
                      _space = space;
                      _boardId = null;
                    }),
                  ),
                ),
                Padding(
                  padding: head.hasError && !head.hasValue
                      ? const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s20, AppSpace.s20, 0)
                      : EdgeInsets.zero,
                  child: Loadable(
                    value: head,
                    onRetry: () => ref.invalidate(communityHeadProvider),
                    errorText: '게시판을 불러오지 못했어요',
                    loading: const SizedBox(),
                    builder: (_) => topics.isEmpty ? const SizedBox() : _topicChips(topics, picked),
                  ),
                ),
                if (_space == freshmanSpace && !writable)
                  const Padding(
                    padding: EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s12, AppSpace.s20, 0),
                    child: MutedText('올해 입학한 학번만 글을 쓸 수 있어요. 댓글은 누구나 달 수 있어요.'),
                  ),
              ],
            ),
            _posts(topics, writable: writable),
            // 글쓰기 버튼이 마지막 글을 가리지 않게 비운다
            SliverToBoxAdapter(child: SizedBox(height: writeButtonSpace + MediaQuery.paddingOf(context).bottom)),
          ],
        ),
      ),
    );
  }

  Widget _topicChips(List<Board> topics, Board? picked) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s12, AppSpace.s20, 0),
    child: Row(
      spacing: AppSpace.s8,
      children: [
        AppChip(label: '전체', selected: picked == null, onTap: () => setState(() => _boardId = null)),
        for (final board in topics)
          AppChip(
            label: board.topic,
            selected: board == picked,
            // 연구실 모집은 연구실로 골라 보는 목록이 따로 있다
            onTap: () =>
                board.id == labBoardId ? context.push('/graduate/recruits') : setState(() => _boardId = board.id),
          ),
      ],
    ),
  );

  Widget _posts(List<Board> topics, {required bool writable}) {
    final provider = postListProvider(_filter);
    final async = ref.watch(provider);
    final Paged<PostSummary>? found = async.value;
    final similar = _query.isEmpty ? null : ref.watch(similarPostsProvider(_filter));
    final close = similar?.found ?? const <PostSummary>[];
    final muted = Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: AppFont.s16);
    if (found == null ? !async.hasError || async.isLoading : found.items.isEmpty && (similar?.waiting ?? false)) {
      return SliverList.list(children: const [_Loading(), _Loading(), _Loading()]);
    }
    if (found == null) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s32, AppSpace.s20, 0),
          child: SectionFailed('글을 불러오지 못했어요. ${errorMessageOf(async.error!)}', onRetry: _refresh),
        ),
      );
    }
    if (found.items.isEmpty && close.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s40),
          child: Text(switch (_query) {
            '' => writable ? '첫 글을 써 보세요.' : '글이 올라오면 여기에 모여요.',
            _ => '맞는 글을 찾지 못했어요. 다른 낱말로 검색해 보세요.',
          }, style: muted),
        ),
      );
    }
    PostRow rowOf(PostSummary post) => PostRow(
      post: post,
      showBoard: _boardId == null,
      boardLabel: topics.where((board) => board.id == post.boardId).firstOrNull?.topic,
      side: AppSpace.s20,
    );
    return SliverMainAxisGroup(
      slivers: [
        SliverList.builder(
          itemCount: found.items.length + (found.hasMore ? 1 : 0),
          itemBuilder: (_, index) => index == found.items.length
              ? LoadMoreButton(label: '글 더 보기', onLoad: ref.read(provider.notifier).loadMore)
              : rowOf(found.items[index]),
        ),
        if (close.isNotEmpty)
          SliverList.list(
            children: [
              Padding(
                padding: _side,
                child: SimilarTitle(count: close.length, alone: found.items.isEmpty),
              ),
              for (final post in close) rowOf(post),
            ],
          ),
      ],
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpace.s14,
      children: [Skeleton(width: 200), Skeleton(), Skeleton(width: 140)],
    ),
  );
}
