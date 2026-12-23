import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/notice_snack_bar.dart';
import '../../../../core/widgets/refetch_on_return.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../domain/entities/paged.dart';
import '../../domain/entities/post.dart';
import '../community_labels.dart';
import '../providers/community_data_providers.dart';
import '../widgets/community_gate.dart';
import '../widgets/load_more_button.dart';
import '../widgets/post_row.dart';

const _searchPath = 'M10.5 4a6.5 6.5 0 1 0 0 13 6.5 6.5 0 0 0 0-13zM15.5 15.5 20 20';
const _closePath = 'M7 7l10 10M17 7L7 17';
const _bellPath = 'M6.5 16.5V11a5.5 5.5 0 0 1 11 0v5.5l1.5 1.5H5ZM10.5 20.5h3';
const _penPath = 'M5 19l1-4L16.5 4.5l3 3L9 18Z';
const _side = EdgeInsets.symmetric(horizontal: 20);

/// 커뮤니티 탭. 게시판 고르기, 인기 글, 최신 글이 차례로 있다.
class CommunityPage extends StatelessWidget {
  const CommunityPage({super.key});

  @override
  Widget build(BuildContext context) => CommunityGate(builder: (_) => const _Feed());
}

class _Feed extends ConsumerStatefulWidget {
  const _Feed();

  @override
  ConsumerState<_Feed> createState() => _FeedState();
}

class _FeedState extends ConsumerState<_Feed> {
  final _input = TextEditingController();
  String? _boardId;
  String _query = '';
  bool _searching = false;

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

  void _toggleSearch() => setState(() {
    _searching = !_searching;
    if (!_searching) {
      _query = '';
      _input.clear();
    }
  });

  @override
  Widget build(BuildContext context) {
    ref.listen(communityHeadProvider, (_, next) {
      if (next.hasError && !next.isLoading) showNotice(context, errorMessageOf(next.error!));
    });
    final head = ref.watch(communityHeadProvider).value;
    final popular = head?.popular ?? const [];
    final write = Uri(path: '/community/write', queryParameters: {'board': ?_boardId});
    return RefetchOnReturn(
      path: '/community',
      onReturn: _refresh,
      child: Scaffold(
        floatingActionButton: FloatingActionButton.extended(
          heroTag: null,
          onPressed: () => context.push('$write'),
          backgroundColor: context.colors.fgBrand,
          foregroundColor: Colors.white,
          shape: const StadiumBorder(),
          icon: const LineIcon(_penPath, size: 20, color: Colors.white),
          label: const Text('글쓰기', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        ),
        body: RefreshIndicator(
          onRefresh: _refresh,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverList.list(
                children: [
                  _header(head?.unread ?? 0),
                  if (_searching)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
                      child: AppTextField(
                        hint: '제목이나 내용으로 찾아보세요',
                        controller: _input,
                        textInputAction: TextInputAction.search,
                        autofocus: true,
                        onSubmitted: (text) => setState(() => _query = text.trim()),
                      ),
                    ),
                  _chips(head?.boards ?? const []),
                  if (popular.isNotEmpty && _boardId == null && _query.isEmpty) ...[
                    _Popular(posts: popular),
                    const SectionGap(),
                  ],
                ],
              ),
              SliverPadding(padding: _side, sliver: _posts()),
              // 글쓰기 버튼이 마지막 글을 가리지 않게 비운다
              const SliverToBoxAdapter(child: SizedBox(height: 96)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(int unread) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 10, 0),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text('커뮤니티', style: Theme.of(context).textTheme.headlineMedium),
            ),
          ),
          IconButton(
            tooltip: _searching ? '검색 닫기' : '글 검색',
            onPressed: _toggleSearch,
            icon: LineIcon(_searching ? _closePath : _searchPath),
          ),
          IconButton(
            tooltip: unread == 0 ? '알림함' : '알림함, 읽지 않은 알림 $unread개',
            onPressed: () => context.push('/community/notifications'),
            icon: Badge(
              isLabelVisible: unread > 0,
              smallSize: 9,
              backgroundColor: context.colors.fgBrand,
              child: const LineIcon(_bellPath),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chips(List<Board> boards) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        spacing: 8,
        children: [
          AppChip(label: '전체', selected: _boardId == null, onTap: () => setState(() => _boardId = null)),
          for (final board in boards)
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
    final muted = Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 16);
    if (found == null) {
      if (!async.hasError || async.isLoading) {
        return SliverList.list(children: const [_Loading(), _Loading(), _Loading()]);
      }
      return SliverList.list(
        children: [
          const SizedBox(height: 32),
          Text('글을 불러오지 못했어요\n${errorMessageOf(async.error!)}', style: muted),
          const SizedBox(height: 16),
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
          padding: const EdgeInsets.symmetric(vertical: 40),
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
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
          child: Text('인기 글', style: textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w800)),
        ),
        for (final (index, post) in posts.indexed)
          MergeSemantics(
            child: InkWell(
              onTap: () => context.push('/community/${post.id}'),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                child: Row(
                  spacing: 12,
                  children: [
                    Text(
                      '${index + 1}',
                      style: textTheme.bodyLarge?.copyWith(color: colors.fgBrand, fontWeight: FontWeight.w800),
                    ),
                    Expanded(
                      child: Text(
                        post.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodyLarge,
                      ),
                    ),
                    Text('좋아요 ${post.likeCount}', style: textTheme.bodyMedium?.copyWith(color: colors.fgSubtle)),
                  ],
                ),
              ),
            ),
          ),
        const SizedBox(height: 14),
      ],
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 10,
      children: [Skeleton(width: 200, height: 22), Skeleton(), Skeleton(width: 140)],
    ),
  );
}
