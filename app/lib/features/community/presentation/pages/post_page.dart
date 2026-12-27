import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/appear.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_refresh_view.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../auth/presentation/keeps_draft.dart';
import '../../../auth/domain/entities/me.dart';
import '../../../lab_post/presentation/widgets/lab_facts.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../community_providers.dart';
import '../../domain/entities/comment.dart';
import '../../domain/entities/moderation.dart';
import '../../domain/entities/post.dart';
import '../community_labels.dart';
import '../providers/community_data_providers.dart';
import '../widgets/attachments.dart';
import '../widgets/author_name.dart';
import '../widgets/comment_composer.dart';
import '../widgets/comment_row.dart';
import '../widgets/community_gate.dart';
import '../widgets/content_menu.dart';
import '../widgets/like_button.dart';
import '../widgets/next_posts.dart';
import '../widgets/pending_view.dart';

/// 글 상세. 글과 댓글은 위에서 스크롤하고 댓글 칸은 화면 아래에 붙어 있다.
class PostPage extends StatelessWidget {
  const PostPage({super.key, required this.id, this.justPosted = false});

  final String id;

  /// 방금 올린 글이다.
  final bool justPosted;

  @override
  Widget build(BuildContext context) => BackScaffold(
    body: CommunityGate(
      builder: (me) => _Thread(id: id, me: me, justPosted: justPosted),
    ),
  );
}

class _Thread extends ConsumerStatefulWidget {
  const _Thread({required this.id, required this.me, required this.justPosted});

  final String id;
  final Me me;
  final bool justPosted;

  @override
  ConsumerState<_Thread> createState() => _ThreadState();
}

typedef _Draft = ({String text, CommentTask? task});

class _ThreadState extends ConsumerState<_Thread> with KeepsDraft<_Thread, _Draft> {
  final _input = TextEditingController();
  final _focus = FocusNode();
  CommentTask? _task;

  @override
  String get draftName => '댓글 ${widget.id}';

  @override
  _Draft get draft => (text: _input.text, task: _task);

  @override
  set draft(_Draft kept) {
    _input.text = kept.text;
    _task = kept.task;
  }

  @override
  void dispose() {
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _start(CommentTask? task) {
    setState(() => _task = task);
    _input.text = task != null && task.isEdit ? task.comment.content : '';
    _focus.requestFocus();
  }

  Future<void> _refresh() async {
    try {
      ref.invalidate(postThreadProvider(widget.id));
      await ref.read(postThreadProvider(widget.id).future);
    } catch (_) {
      // 받지 못한 것은 build의 listen이 알린다
    }
  }

  Future<void> _reloadComments() => attempt(context, ref.read(postThreadProvider(widget.id).notifier).reloadComments);

  // 글쓴이의 댓글에서 차단하면 글도 볼 수 없게 된다
  Future<void> _afterGone() async {
    try {
      await ref.read(postThreadProvider(widget.id).notifier).reloadComments();
    } catch (error) {
      if (!mounted) return;
      error is AppException && error.statusCode == 404 ? _leave() : showErrorNotice(context, errorMessageOf(error));
    }
  }

  /// 올렸는지를 돌려준다.
  Future<bool> _send(String content, AuthorDisplay display) async {
    final repository = ref.read(communityRepositoryProvider);
    final task = _task;
    final sent = await attempt(
      context,
      () => task != null && task.isEdit
          ? repository.updateComment(task.comment.id, content)
          : repository.createComment(widget.id, content, display, parentId: task?.comment.id),
    );
    if (!sent || !mounted) return sent;
    _input.clear();
    _focus.unfocus();
    setState(() => _task = null);
    await _reloadComments();
    return true;
  }

  // 지우거나 차단해서 더 볼 수 없으면 온 곳으로 돌아간다
  void _leave() => context.canPop() ? context.pop() : context.go('/community');

  @override
  Widget build(BuildContext context) {
    final provider = postThreadProvider(widget.id);
    ref.listen(provider, (_, next) {
      // 보던 값이 있으면 화면은 그대로 두고 알리기만 한다
      if (next.hasError && !next.isLoading && next.value != null) showErrorNotice(context, errorMessageOf(next.error!));
    });
    final async = ref.watch(provider);
    final thread = async.value;
    if (thread == null) {
      // 주소가 글 번호 모양이 아니면 400, 지웠거나 볼 수 없는 글이면 404다
      if (async.error case AppException(statusCode: 404 || 400) when !async.isLoading) {
        return MessageView(
          message: '글을 찾지 못했어요\n지웠거나 볼 수 없는 글이에요.',
          actionLabel: '커뮤니티로 가기',
          onAction: () => context.go('/community'),
        );
      }
      return PendingView(async: async, failed: '글을 불러오지 못했어요', onRetry: () => ref.invalidate(provider));
    }
    return Column(
      children: [
        Expanded(
          // ponytail: 댓글을 한 번에 다 그린다. 댓글이 수백 개인 글이 생기면 보이는 것만 그리게 바꾼다
          child: AppRefreshView(
            onRefresh: _refresh,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverToBoxAdapter(
                child: Appear(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _article(thread.post),
                      const SectionGap(),
                      _comments(thread.comments),
                      NextPosts((id: widget.id, boardId: thread.post.boardId, justPosted: widget.justPosted)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        CommentComposer(
          me: widget.me,
          // 익명으로 쓴 내 글에 댓글을 달다가 이름이 드러나지 않게 글과 같은 익명으로 시작한다
          initialDisplay: thread.post.mine && thread.post.authorDisplay == AuthorDisplay.anonymous
              ? AuthorDisplay.anonymous
              : AuthorDisplay.partial,
          controller: _input,
          focusNode: _focus,
          task: _task,
          onCancel: () => _start(null),
          onSend: _send,
        ),
      ],
    );
  }

  void _edit(Post post) {
    switch (post.boardId) {
      case marketBoardId:
        context.push('/market/${post.id}/edit');
      case gatherBoardId:
        context.push('/community/gather/${post.id}/edit');
      case labBoardId:
        context.push('/graduate/recruits/${post.id}/edit');
      default:
        context.push('/community/${post.id}/edit');
    }
  }

  Widget _article(Post post) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final target = (kind: TargetKind.post, id: post.id);
    final meta = textTheme.bodyMedium?.copyWith(fontSize: AppFont.s15);
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  post.boardName,
                  style: textTheme.bodyMedium?.copyWith(
                    fontSize: AppFont.s15,
                    fontWeight: AppFont.bold,
                    color: colors.fgBrand,
                  ),
                ),
              ),
              ContentMenu(
                target: target,
                mine: post.mine,
                anonymous: post.authorDisplay == AuthorDisplay.anonymous,
                onEdit: () => _edit(post),
                onGone: _leave,
              ),
            ],
          ),
          Semantics(
            header: true,
            child: Text(keepWords(post.title), style: textTheme.headlineMedium?.copyWith(fontSize: AppFont.s22)),
          ),
          const SizedBox(height: AppSpace.s8),
          Wrap(
            children: [
              AuthorName(post.author, profileId: post.authorProfileId, style: meta),
              Text(' · ${ago(post.createdAt)}', style: meta),
            ],
          ),
          const SizedBox(height: AppSpace.s20),
          if (post.boardId == labBoardId) ...[LabFacts(postId: post.id), const SizedBox(height: AppSpace.s20)],
          Text(
            keepWords(post.content),
            style: textTheme.bodyLarge?.copyWith(fontSize: AppFont.s16, height: 1.65, fontWeight: AppFont.regular),
          ),
          if (post.files.isNotEmpty) ...[
            const SizedBox(height: AppSpace.s20),
            Attachments(postId: post.id, files: post.files),
          ],
          const SizedBox(height: AppSpace.s20),
          LikeButton(target: target, mine: post.mine, liked: post.liked, count: post.likeCount),
        ],
      ),
    );
  }

  Widget _comments(List<Comment> comments) {
    final textTheme = Theme.of(context).textTheme;
    final count = comments.fold(0, (sum, comment) => sum + (comment.deleted ? 0 : 1) + comment.replies.length);
    Widget row(Comment comment, {bool isReply = false}) => CommentRow(
      key: ValueKey(comment.id),
      comment: comment,
      isReply: isReply,
      onReply: () => _start((comment: comment, isEdit: false)),
      onEdit: () => _start((comment: comment, isEdit: true)),
      onGone: _afterGone,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s20, AppSpace.s20, AppSpace.s24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(header: true, child: Text('댓글 $count', style: textTheme.titleLarge)),
          if (comments.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpace.s32),
              child: Text('첫 댓글을 남겨 보세요.', style: textTheme.bodyMedium?.copyWith(fontSize: AppFont.s16)),
            ),
          for (final comment in comments) ...[
            row(comment),
            for (final reply in comment.replies) row(reply, isReply: true),
          ],
        ],
      ),
    );
  }
}
