import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/entities/market_community.dart';
import '../../market_providers.dart';
import '../market_labels.dart';
import '../providers/market_data_providers.dart';
import 'content_menu.dart';
import 'option_sheet.dart';

/// 댓글 목록. 답글은 읽기만 하고 들여서 보인다.
class CommentList extends ConsumerWidget {
  const CommentList({super.key, required this.postId});

  final String postId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final comments = ref.watch(marketCommentsProvider(postId));
    final list = comments.value;
    if (list == null || comments.isReloading) {
      return comments.hasError && !comments.isLoading
          ? AppLinkButton(
              label: '댓글을 불러오지 못했어요. 다시 시도하기',
              onPressed: () => ref.invalidate(marketCommentsProvider(postId)),
            )
          : const SizedBox.shrink();
    }
    final count = list.fold(0, (sum, comment) => sum + (comment.deleted ? 0 : 1) + comment.replies.length);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s12,
      children: [
        Text('댓글 $count', style: textTheme.titleLarge),
        if (list.isEmpty) Text('첫 댓글을 남겨 보세요.', style: textTheme.bodyMedium),
        for (final comment in list) ...[
          _CommentRow(postId: postId, comment: comment),
          for (final reply in comment.replies)
            Padding(
              padding: const EdgeInsets.only(left: AppSpace.s24),
              child: _CommentRow(postId: postId, comment: reply),
            ),
        ],
      ],
    );
  }
}

class _CommentRow extends ConsumerWidget {
  const _CommentRow({required this.postId, required this.comment});

  final String postId;
  final MarketComment comment;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    if (comment.deleted) {
      return Text('지운 댓글이에요', style: textTheme.bodyMedium?.copyWith(color: context.colors.fgSubtle));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text.rich(
                TextSpan(
                  text: comment.author,
                  style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700, color: context.colors.fgNeutral),
                  children: [
                    if (comment.postAuthor)
                      TextSpan(
                        text: ' · 글쓴이',
                        style: TextStyle(color: context.colors.fgBrand),
                      ),
                    TextSpan(text: ' · ${agoText(comment.createdAt)}', style: textTheme.bodyMedium),
                  ],
                ),
              ),
            ),
            ContentMenu(
              target: CommunityTarget.comment,
              id: comment.id,
              mine: comment.mine,
              anonymous: comment.author.startsWith('익명'),
              onDelete: () => ref.read(marketRepositoryProvider).deleteComment(comment.id),
              onGone: () => ref.invalidate(marketCommentsProvider(postId)),
            ),
          ],
        ),
        Text(comment.content, style: textTheme.bodyLarge),
      ],
    );
  }
}

/// 화면 아래의 댓글 칸.
class CommentBar extends ConsumerStatefulWidget {
  const CommentBar({super.key, required this.postId, required this.seller});

  final String postId;
  final MarketSeller seller;

  @override
  ConsumerState<CommentBar> createState() => _CommentBarState();
}

class _CommentBarState extends ConsumerState<CommentBar> {
  final _text = TextEditingController();
  var _display = AuthorDisplay.partial;
  var _sending = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _pickDisplay() async {
    final picked = await showOptionSheet<AuthorDisplay>(
      context,
      title: '댓글에 이름을 어떻게 보여 줄까요?',
      message: '관리자는 익명으로 쓴 댓글도 누가 썼는지 볼 수 있어요.',
      options: [
        for (final display in AuthorDisplay.values) (display, '${display.label} · ${widget.seller.labelFor(display)}'),
      ],
    );
    if (picked != null && mounted) setState(() => _display = picked);
  }

  Future<void> _send() async {
    final content = _text.text.trim();
    if (content.isEmpty || _sending) return;
    setState(() => _sending = true);
    final sent = await attempt(
      context,
      () => ref.read(marketRepositoryProvider).addComment(widget.postId, content, _display),
    );
    if (!mounted) return;
    if (sent) {
      _text.clear();
      ref.invalidate(marketCommentsProvider(widget.postId));
    }
    setState(() => _sending = false);
  }

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      border: Border(top: BorderSide(color: context.colors.strokeWeak)),
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s4, AppSpace.s20, AppSpace.s12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppLinkButton(label: '${widget.seller.labelFor(_display)} ▾', onPressed: _pickDisplay),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: AppSpace.s8,
            children: [
              Expanded(
                child: AppTextField(
                  controller: _text,
                  hint: '댓글을 적어 보세요',
                  minLines: 1,
                  maxLines: 4,
                  maxLength: 1000,
                  onChanged: (_) => setState(() {}),
                ),
              ),
              FilledButton(
                onPressed: _text.text.trim().isEmpty || _sending ? null : _send,
                style: FilledButton.styleFrom(minimumSize: const Size(64, 52)),
                child: const Text('올리기'),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
