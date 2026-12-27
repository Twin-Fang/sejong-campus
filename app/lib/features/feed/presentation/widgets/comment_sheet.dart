import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/empty_view.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../auth/presentation/keeps_draft.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../community/presentation/widgets/content_menu.dart';
import '../../../community/presentation/widgets/pending_view.dart';
import '../../../official/domain/entities/official.dart';
import '../../../official/presentation/providers/official_data_providers.dart';
import '../../../official/presentation/widgets/uploaded_by.dart';
import '../../../official/presentation/widgets/writer_picker.dart';
import '../../domain/entities/feed_comment.dart';
import '../../domain/entities/feed_post.dart';
import '../../domain/repositories/feed_repository.dart';
import '../../feed_providers.dart';
import '../feed_labels.dart';
import '../providers/feed_data_providers.dart';
import 'author_face.dart';
import 'feed_menu.dart';

// 서버 FeedCommentCreateRequest의 @Size와 맞춘다
const _maxLength = 1000;

/// 화면에서 차지하는 높이. 뒤의 사진이 조금 보인다.
const _portion = .74;

/// 사진을 보던 자리에서 댓글을 연다.
Future<void> showCommentSheet(BuildContext context, String postId) =>
    showAppBottomSheet<void>(context, builder: (_) => _CommentSheet(postId));

/// 댓글 칸이 하는 일. [isEdit]면 고치고 아니면 답글을 쓴다. 없으면 새 댓글이다.
typedef _Task = ({FeedComment comment, bool isEdit});

typedef _Draft = ({String text, _Task? task, OfficialAccount? account});

class _CommentSheet extends ConsumerStatefulWidget {
  const _CommentSheet(this.postId);

  final String postId;

  @override
  ConsumerState<_CommentSheet> createState() => _CommentSheetState();
}

class _CommentSheetState extends ConsumerState<_CommentSheet> with KeepsDraft<_CommentSheet, _Draft> {
  final _input = TextEditingController();
  final _focus = FocusNode();
  _Task? _task;

  /// 누구 이름으로 남길지. 창을 열 때마다 내 이름(null)부터고, 창을 닫을 때까지 이어진다.
  OfficialAccount? _account;
  bool _busy = false;

  @override
  String get draftName => '사진 댓글 ${widget.postId}';

  @override
  _Draft get draft => (text: _input.text, task: _task, account: _account);

  @override
  set draft(_Draft kept) {
    _input.text = kept.text;
    _task = kept.task;
    _account = kept.account;
  }

  @override
  void initState() {
    super.initState();
    // 그사이 단체를 맡았거나 빠졌을 수 있다
    Future.microtask(() {
      if (mounted) ref.invalidate(myOfficialsProvider);
    });
  }

  @override
  void dispose() {
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _reload() => attempt(context, ref.read(feedCommentsProvider(widget.postId).notifier).reload);

  void _start(_Task? task) {
    setState(() => _task = task);
    _input.text = task != null && task.isEdit ? task.comment.content : '';
    task == null ? _focus.unfocus() : _focus.requestFocus();
  }

  Future<void> _send() async {
    setState(() => _busy = true);
    final repository = ref.read(feedRepositoryProvider);
    final task = _task;
    final content = _input.text;
    final sent = await attempt(
      context,
      () => task != null && task.isEdit
          ? repository.updateComment(task.comment.id, content)
          : repository.createComment(widget.postId, content, parentId: task?.comment.id, accountId: _account?.id),
    );
    if (!mounted) return;
    if (sent) {
      _start(null);
      await _reload();
    }
    // 운영자에서 빠졌거나 계정이 멈췄으면 고를 수 있는 이름도 바뀐다
    if (!sent && _account != null) ref.invalidate(myOfficialsProvider);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final provider = feedCommentsProvider(widget.postId);
    final async = ref.watch(provider);
    final comments = async.isReloading ? null : async.value;
    final count = ref.watch(feedPostsProvider.select((posts) => posts[widget.postId]?.commentCount)) ?? 0;
    final screen = MediaQuery.of(context);
    // 키보드가 뜨면 그만큼 줄어서 머리글이 화면 밖으로 나가지 않는다. 손잡이의 높이 48을 뺀다
    final height = min(
      screen.size.height * _portion,
      screen.size.height - screen.viewInsets.bottom - screen.viewPadding.top - 48,
    );
    return SizedBox(
      height: height,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
            child: Semantics(
              header: true,
              child: Text(
                count == 0 ? '댓글' : '댓글 $count',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: AppFont.s21),
              ),
            ),
          ),
          Expanded(child: _list(async, comments)),
          _composer(),
        ],
      ),
    );
  }

  Widget _list(AsyncValue<Object?> async, List<FeedComment>? comments) {
    if (comments == null) {
      if (async.hasError && !async.isLoading) {
        return PendingView(
          async: async,
          failed: '댓글을 불러오지 못했어요',
          onRetry: () => ref.invalidate(feedCommentsProvider(widget.postId)),
        );
      }
      return const SkeletonList(row: SkeletonRow(leading: 32));
    }
    if (comments.isEmpty) {
      return const SingleChildScrollView(
        child: EmptyView(icon: chatPath, title: '첫 댓글을 남겨 보세요', message: '사진을 보고 떠오른 말을 적어 주세요.'),
      );
    }
    Widget row(FeedComment comment, {bool isReply = false}) => _Row(
      key: ValueKey(comment.id),
      postId: widget.postId,
      comment: comment,
      isReply: isReply,
      onReply: () => _start((comment: comment, isEdit: false)),
      onEdit: () => _start((comment: comment, isEdit: true)),
      onGone: _reload,
    );
    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s12, AppSpace.s8, AppSpace.s12),
      children: [
        for (final comment in comments) ...[
          row(comment),
          for (final reply in comment.replies) row(reply, isReply: true),
        ],
      ],
    );
  }

  Widget _composer() {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final style = textTheme.bodyLarge?.copyWith(fontWeight: AppFont.regular);
    final task = _task, account = _account;
    // 친구에게만 보인 글에는 단체의 이름으로 남길 수 없고, 고칠 때는 이름을 바꿀 수 없다
    final audience = ref.watch(feedPostsProvider.select((posts) => posts[widget.postId]?.audience));
    final canPick = audience == FeedAudience.all && ref.watch(writableOfficialsProvider).isNotEmpty;
    final picksWriter = (canPick || account != null) && !(task?.isEdit ?? false);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.strokeWeak)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s12, AppSpace.s20, AppSpace.s12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (task != null)
              Row(
                children: [
                  Expanded(
                    child: Text(
                      task.isEdit ? '댓글을 고치고 있어요' : '${authorLabel(task.comment.author!)}에게 답글을 쓰고 있어요',
                      style: textTheme.bodyMedium,
                    ),
                  ),
                  AppLinkButton(label: '그만두기', onPressed: _busy ? null : () => _start(null)),
                ],
              ),
            if (account != null && picksWriter)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpace.s6),
                child: Text(
                  keepWords('${account.name} 이름으로 남겨요'),
                  style: textTheme.bodyMedium?.copyWith(color: colors.fgBrand, fontWeight: AppFont.bold),
                ),
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              spacing: AppSpace.s8,
              children: [
                if (picksWriter)
                  CommenterButton(selected: account, onChanged: (account) => setState(() => _account = account)),
                Expanded(
                  child: TextField(
                    controller: _input,
                    focusNode: _focus,
                    minLines: 1,
                    maxLines: 4,
                    maxLength: _maxLength,
                    style: style,
                    decoration: InputDecoration(
                      hintText: task != null && !task.isEdit ? '답글을 적어 보세요' : '댓글을 적어 보세요',
                      hintStyle: style?.copyWith(color: colors.fgSubtle),
                      counterText: '',
                      isDense: true,
                      filled: true,
                      fillColor: colors.bgNeutralWeak,
                      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppRadius.r3),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                ValueListenableBuilder(
                  valueListenable: _input,
                  builder: (_, value, _) => AppButton(
                    label: '올리기',
                    compact: true,
                    onPressed: _busy || value.text.trim().isEmpty ? null : _send,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 댓글이나 답글 하나. 지웠거나 볼 수 없는 댓글은 자리만 보인다.
class _Row extends ConsumerWidget {
  const _Row({
    super.key,
    required this.postId,
    required this.comment,
    required this.isReply,
    required this.onReply,
    required this.onEdit,
    required this.onGone,
  });

  static const _avatar = 32.0;

  final String postId;
  final FeedComment comment;
  final bool isReply;
  final VoidCallback onReply;
  final VoidCallback onEdit;
  final VoidCallback onGone;

  void _openProfile(BuildContext context) {
    final router = GoRouter.of(context);
    // 프로필은 창 아래에 열려서 먼저 닫는다
    Navigator.pop(context);
    router.push(authorPath(comment.author!));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final author = comment.author;
    final indent = EdgeInsets.only(left: isReply ? _avatar + AppSpace.s12 : 0);
    if (author == null) {
      return Padding(
        padding: indent.add(const EdgeInsets.symmetric(vertical: AppSpace.s14)),
        child: Text('지운 댓글이에요', style: textTheme.bodyMedium?.copyWith(color: colors.fgSubtle)),
      );
    }
    final small = TextButton.styleFrom(
      foregroundColor: colors.fgSubtle,
      minimumSize: const Size(44, 44),
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s8),
      textStyle: textTheme.labelLarge?.copyWith(fontSize: AppFont.s14),
    );
    return Padding(
      padding: indent,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpace.s12,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: AppSpace.s8),
            child: AuthorFace(author, size: _avatar),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: AppSpace.s8),
                Wrap(
                  spacing: AppSpace.s6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Semantics(
                      link: true,
                      child: GestureDetector(
                        onTap: () => _openProfile(context),
                        child: AuthorName(
                          author,
                          style: textTheme.bodyLarge?.copyWith(fontSize: AppFont.s14, fontWeight: AppFont.bold),
                        ),
                      ),
                    ),
                    if (comment.postAuthor)
                      Text(
                        '글쓴이',
                        style: textTheme.labelSmall?.copyWith(color: colors.fgBrand, fontWeight: AppFont.bold),
                      ),
                    Text(ago(comment.createdAt), style: textTheme.labelSmall?.copyWith(color: colors.fgSubtle)),
                  ],
                ),
                Text(keepWords(comment.content), style: textTheme.bodyLarge?.copyWith(fontWeight: AppFont.regular)),
                UploadedBy(comment.uploader, isComment: true),
                // 버튼의 그림이 댓글과 왼쪽 줄이 맞게 안쪽 여백만큼 당긴다
                Transform.translate(
                  offset: const Offset(-AppSpace.s8, 0),
                  child: Wrap(
                    children: [
                      Semantics(
                        button: true,
                        toggled: comment.liked,
                        label: '댓글 좋아요 ${comment.likeCount}',
                        excludeSemantics: true,
                        onTap: () => _like(context, ref),
                        child: TextButton.icon(
                          onPressed: () => _like(context, ref),
                          style: small,
                          icon: LineIcon(
                            heartPath,
                            size: 18,
                            color: comment.liked ? colors.fgBrand : colors.fgSubtle,
                            filled: comment.liked,
                          ),
                          label: Text(
                            '${comment.likeCount}',
                            style: comment.liked ? TextStyle(color: colors.fgBrand) : null,
                          ),
                        ),
                      ),
                      if (!isReply) TextButton(onPressed: onReply, style: small, child: const Text('답글 쓰기')),
                    ],
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: '댓글 더 보기',
            onPressed: () => openFeedMenu(
              context,
              ref,
              target: (kind: FeedTargetKind.comment, id: comment.id),
              mine: comment.mine,
              author: author,
              onEdit: onEdit,
              onGone: onGone,
            ),
            icon: LineIcon(morePath, size: 20, color: colors.fgSubtle),
          ),
        ],
      ),
    );
  }

  void _like(BuildContext context, WidgetRef ref) {
    AppHaptics.light();
    attempt(context, () => ref.read(feedCommentsProvider(postId).notifier).setLiked(comment.id, liked: !comment.liked));
  }
}
