import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/empty_view.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/section_failed.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../auth/domain/entities/avatar.dart';
import '../../../auth/presentation/keeps_draft.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../official/domain/entities/official.dart';
import '../../../official/presentation/providers/official_data_providers.dart';
import '../../../official/presentation/widgets/uploaded_by.dart';
import '../../../official/presentation/widgets/writer_picker.dart';
import '../../domain/entities/feed_comment.dart';
import '../../domain/entities/feed_post.dart';
import '../../domain/repositories/feed_repository.dart';
import '../../feed_providers.dart';
import '../feed_labels.dart';
import '../feed_tone.dart';
import '../providers/feed_data_providers.dart';
import 'author_face.dart';
import 'feed_menu.dart';
import 'feed_sheet.dart';
import 'send_sheet.dart';
import 'story_ring.dart';

// 서버 FeedCommentCreateRequest의 @Size와 맞춘다
const _maxLength = 1000;

/// 사진을 보던 자리에서 댓글을 연다.
Future<void> showCommentSheet(BuildContext context, String postId) =>
    showFeedSheet<void>(context, transparent: true, builder: (_) => _CommentSheet(postId));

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

  /// 답글을 펼친 댓글.
  final _opened = <String>{};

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
    _focus.addListener(() => setState(() {}));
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
      if (task != null && !task.isEdit) _opened.add(task.comment.id);
      _start(null);
      await _reload();
    }
    // 운영자에서 빠졌거나 계정이 멈췄으면 고를 수 있는 이름도 바뀐다
    if (!sent && _account != null) ref.invalidate(myOfficialsProvider);
    if (mounted) setState(() => _busy = false);
  }

  void _addEmoji(String emoji) {
    AppHaptics.select();
    final at = _input.selection.isValid ? _input.selection : TextSelection.collapsed(offset: _input.text.length);
    if (_input.text.length + emoji.length > _maxLength) return;
    _input.value = TextEditingValue(
      text: _input.text.replaceRange(at.start, at.end, emoji),
      selection: TextSelection.collapsed(offset: at.start + emoji.length),
    );
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(feedCommentsProvider(widget.postId));
    final comments = async.isReloading ? null : async.value;
    final post = ref.watch(feedPostsProvider.select((posts) => posts[widget.postId]));
    return FeedDragSheet(
      expanded: _focus.hasFocus,
      header: Stack(
        alignment: Alignment.topCenter,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 13),
            child: Semantics(
              header: true,
              child: Text(
                '댓글',
                style: FeedText.s14.copyWith(fontSize: 17, height: 22 / 17, fontWeight: AppFont.semibold),
              ),
            ),
          ),
          if (post != null)
            Align(
              alignment: Alignment.topRight,
              heightFactor: 1,
              child: Padding(
                padding: const EdgeInsets.only(right: 15.5),
                child: IconButton(
                  tooltip: '보내기',
                  onPressed: () => showPostSendSheet(context, post),
                  style: IconButton.styleFrom(
                    fixedSize: const Size(45, 45),
                    padding: EdgeInsets.zero,
                    backgroundColor: const Color(0xFFF9F9F9),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: const LineIcon(FeedGlyph.plane, size: 28, color: FeedTone.ink),
                ),
              ),
            ),
        ],
      ),
      builder: (_, scroll) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: _list(async, comments, scroll)),
          _composer(),
        ],
      ),
    );
  }

  Widget _list(AsyncValue<Object?> async, List<FeedComment>? comments, ScrollController scroll) {
    // 비어 있거나 기다리는 동안에도 끌어서 판을 움직일 수 있게 스크롤에 담는다
    Widget only(Widget child) => SingleChildScrollView(controller: scroll, child: child);
    if (comments == null) {
      if (async.hasError && !async.isLoading) {
        return only(
          Padding(
            padding: const EdgeInsets.all(AppSpace.s20),
            child: SectionFailed(
              '댓글을 불러오지 못했어요. ${errorMessageOf(async.error!)}',
              onRetry: () => ref.invalidate(feedCommentsProvider(widget.postId)),
            ),
          ),
        );
      }
      return only(const _Waiting());
    }
    if (comments.isEmpty) {
      return only(const EmptyView(icon: chatPath, title: '첫 댓글을 남겨 보세요', message: '사진을 보고 떠오른 말을 적어 주세요.'));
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
      controller: scroll,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.only(top: 18, bottom: AppSpace.s12),
      children: [
        for (final comment in comments) ...[
          row(comment),
          if (comment.replies.isNotEmpty)
            _RepliesToggle(
              count: comment.replies.length,
              isOpen: _opened.contains(comment.id),
              onTap: () => setState(() => _opened.remove(comment.id) || _opened.add(comment.id)),
            ),
          if (_opened.contains(comment.id))
            for (final reply in comment.replies) row(reply, isReply: true),
        ],
      ],
    );
  }

  Widget _composer() {
    final task = _task, account = _account;
    // 친구에게만 보인 글에는 단체의 이름으로 남길 수 없고, 고칠 때는 이름을 바꿀 수 없다
    final audience = ref.watch(feedPostsProvider.select((posts) => posts[widget.postId]?.audience));
    final canPick = audience == FeedAudience.all && ref.watch(writableOfficialsProvider).isNotEmpty;
    final picksWriter = (canPick || account != null) && !(task?.isEdit ?? false);
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(21.5),
      borderSide: const BorderSide(color: Color(0xFFEFF0F2)),
    );
    final media = MediaQuery.of(context);
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: FeedTone.fill)),
      ),
      child: Padding(
        padding: EdgeInsets.only(
          bottom: max(media.viewInsets.bottom + AppSpace.s6, media.viewPadding.bottom + AppSpace.s4),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Row(
                children: [
                  for (final emoji in commentEmojis)
                    Expanded(
                      child: Semantics(
                        button: true,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _addEmoji(emoji),
                          child: SizedBox(
                            height: 49,
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Center(
                                child: Text(
                                  emoji,
                                  textScaler: TextScaler.noScaling,
                                  style: const TextStyle(fontSize: 25, height: 1),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (task != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        task.isEdit ? '댓글을 고치고 있어요' : '${authorLabel(task.comment.author!)}에게 답글을 쓰고 있어요',
                        style: FeedText.s14.tint(FeedTone.sub),
                      ),
                    ),
                    AppLinkButton(label: '그만두기', onPressed: _busy ? null : () => _start(null)),
                  ],
                ),
              ),
            if (account != null && picksWriter)
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpace.s16, 0, AppSpace.s16, AppSpace.s6),
                child: Text(keepWords('${account.name} 이름으로 남겨요'), style: FeedText.s14.strong.tint(FeedTone.go)),
              ),
            Padding(
              // 답글을 쓰기 시작해 위에 줄이 늘어도 칸이 새로 만들어지지 않아야 자판이 올라온다
              key: const ValueKey('input'),
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                spacing: 8.5,
                children: [
                  if (picksWriter)
                    CommenterButton(selected: account, onChanged: (account) => setState(() => _account = account))
                  else
                    RoundFace(ref.watch(meProvider).value?.avatar ?? Avatar.gate, size: 44),
                  Expanded(
                    child: Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        TextField(
                          controller: _input,
                          focusNode: _focus,
                          minLines: 1,
                          maxLines: 4,
                          maxLength: _maxLength,
                          style: FeedText.s14,
                          cursorColor: FeedTone.go,
                          decoration: InputDecoration(
                            hintText: task != null && !task.isEdit ? '답글을 적어 보세요' : '댓글을 적어 보세요',
                            hintStyle: FeedText.s14.tint(FeedTone.sub),
                            counterText: '',
                            isDense: true,
                            contentPadding: const EdgeInsets.fromLTRB(9, 12.5, 48, 12.5),
                            enabledBorder: border,
                            focusedBorder: border,
                          ),
                        ),
                        ValueListenableBuilder(
                          valueListenable: _input,
                          builder: (_, value, _) => value.text.trim().isEmpty
                              ? const SizedBox.shrink()
                              : _SendButton(onTap: _busy ? null : _send),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 적은 것이 있을 때 칸 안의 오른쪽에 나오는 올리기 단추.
class _SendButton extends StatelessWidget {
  const _SendButton({required this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: '올리기',
    onPressed: onTap,
    style: IconButton.styleFrom(
      fixedSize: const Size(52, 43),
      minimumSize: Size.zero,
      padding: EdgeInsets.zero,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    ),
    icon: Container(
      width: 40,
      height: 32,
      decoration: ShapeDecoration(
        color: onTap == null ? FeedTone.go.withValues(alpha: .4) : FeedTone.go,
        shape: const StadiumBorder(),
      ),
      child: const Center(child: LineIcon(FeedGlyph.send, size: 18, color: AppColors.onSolid, strokeWidth: 2.8)),
    ),
  );
}

class _Waiting extends StatelessWidget {
  const _Waiting();

  @override
  Widget build(BuildContext context) => Semantics(
    label: '불러오고 있어요',
    child: Padding(
      padding: const EdgeInsets.fromLTRB(11.5, 18, 48, 0),
      child: Column(
        spacing: 28,
        children: [
          for (var index = 0; index < 4; index++)
            const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpace.s8,
              children: [
                Skeleton(width: 32, height: 32, radius: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppSpace.s8,
                    children: [Skeleton(width: 84, height: 12), Skeleton(height: 14)],
                  ),
                ),
              ],
            ),
        ],
      ),
    ),
  );
}

/// "── 답글 2개 보기". 답글은 접어 두고 누르면 펼친다.
class _RepliesToggle extends StatelessWidget {
  const _RepliesToggle({required this.count, required this.isOpen, required this.onTap});

  final int count;
  final bool isOpen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    expanded: isOpen,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(53.5, 0, AppSpace.s16, 20),
        child: Row(
          spacing: 9,
          children: [
            const SizedBox(width: 23, height: 1, child: ColoredBox(color: FeedTone.line)),
            Flexible(child: Text(isOpen ? '답글 숨기기' : '답글 $count개 보기', style: FeedText.s12.medium)),
          ],
        ),
      ),
    ),
  );
}

/// 댓글이나 답글 하나. 길게 누르면 메뉴가 나온다. 지웠거나 볼 수 없는 댓글은 자리만 보인다.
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

  void _openMenu(BuildContext context, WidgetRef ref) {
    AppHaptics.select();
    openFeedMenu(
      context,
      ref,
      target: (kind: FeedTargetKind.comment, id: comment.id),
      mine: comment.mine,
      author: comment.author!,
      onEdit: onEdit,
      onGone: onGone,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final author = comment.author;
    // 답글은 얼굴이 작고 글이 32만큼 더 들어간다
    final left = isReply ? 50.5 : 11.5, face = isReply ? 24.0 : 32.0, gap = isReply ? 9.0 : 8.0;
    if (author == null) {
      return Padding(
        padding: EdgeInsets.fromLTRB(left, AppSpace.s6, AppSpace.s16, AppSpace.s20),
        child: Text('지운 댓글이에요', style: FeedText.s14.tint(FeedTone.sub)),
      );
    }
    return Semantics(
      container: true,
      customSemanticsActions: {const CustomSemanticsAction(label: '댓글 더 보기'): () => _openMenu(context, ref)},
      child: GestureDetector(
        excludeFromSemantics: true,
        behavior: HitTestBehavior.opaque,
        onLongPress: () => _openMenu(context, ref),
        child: Padding(
          padding: EdgeInsets.only(left: left, right: 5.5),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.only(top: isReply ? 4 : 0),
                child: GestureDetector(
                  excludeFromSemantics: true,
                  onTap: () => _openProfile(context),
                  child: AuthorFace(author, size: face),
                ),
              ),
              SizedBox(width: gap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 1),
                    Wrap(
                      spacing: AppSpace.s4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Semantics(
                          link: true,
                          child: GestureDetector(
                            onTap: () => _openProfile(context),
                            child: AuthorName(author, style: FeedText.s12.strong.tint(FeedTone.ink)),
                          ),
                        ),
                        Text(
                          [ago(comment.createdAt).replaceFirst(' 전', ''), if (comment.postAuthor) '글쓴이'].join(' · '),
                          style: FeedText.s12,
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(keepWords(comment.content), style: FeedText.s14),
                    UploadedBy(comment.uploader, isComment: true),
                    if (isReply)
                      const SizedBox(height: 13)
                    else
                      Semantics(
                        button: true,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: onReply,
                          child: Padding(
                            padding: EdgeInsets.only(
                              top: 4,
                              right: AppSpace.s16,
                              bottom: comment.replies.isEmpty ? 11 : 7,
                            ),
                            child: Text('답글 달기', style: FeedText.s12.medium),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              _likeButton(context, ref),
            ],
          ),
        ),
      ),
    );
  }

  Widget _likeButton(BuildContext context, WidgetRef ref) => Semantics(
    button: true,
    toggled: comment.liked,
    label: '댓글 좋아요 ${comment.likeCount}',
    excludeSemantics: true,
    onTap: () => _like(context, ref),
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _like(context, ref),
      child: Container(
        width: 44,
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.only(top: 17),
        child: Column(
          spacing: 2,
          children: [
            LineIcon(
              FeedGlyph.heart,
              size: 20,
              color: comment.liked ? FeedTone.like : FeedTone.sub,
              filled: comment.liked,
            ),
            if (comment.likeCount > 0)
              Text(
                '${comment.likeCount}',
                textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.4),
                style: FeedText.s12,
              ),
          ],
        ),
      ),
    ),
  );

  void _like(BuildContext context, WidgetRef ref) {
    AppHaptics.light();
    attempt(context, () => ref.read(feedCommentsProvider(postId).notifier).setLiked(comment.id, liked: !comment.liked));
  }
}
