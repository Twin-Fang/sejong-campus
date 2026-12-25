import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../domain/entities/comment.dart';
import '../../domain/entities/moderation.dart';
import '../../domain/entities/post.dart';
import '../community_labels.dart';
import 'author_name.dart';
import 'content_menu.dart';
import 'like_button.dart';

const _replyPath = 'M6 5v7a3 3 0 0 0 3 3h9M14 11l4 4-4 4';

/// 댓글이나 답글 하나. 지운 댓글은 자리만 보인다.
class CommentRow extends StatelessWidget {
  const CommentRow({
    super.key,
    required this.comment,
    required this.isReply,
    required this.onReply,
    required this.onEdit,
    required this.onGone,
  });

  final Comment comment;
  final bool isReply;
  final VoidCallback onReply;
  final VoidCallback onEdit;
  final VoidCallback onGone;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    if (comment.deleted) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s14),
            child: Text(
              '지운 댓글이에요',
              style: textTheme.bodyMedium?.copyWith(fontSize: AppFont.s16, color: colors.fgSubtle),
            ),
          ),
          const Divider(),
        ],
      );
    }
    final target = (kind: TargetKind.comment, id: comment.id);
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Wrap(
                spacing: AppSpace.s8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  AuthorName(
                    comment.author,
                    profileId: comment.authorProfileId,
                    style: textTheme.bodyLarge?.copyWith(fontSize: AppFont.s15, fontWeight: AppFont.bold),
                  ),
                  if (comment.postAuthor)
                    Text(
                      '글쓴이',
                      style: textTheme.labelSmall?.copyWith(color: colors.fgBrand, fontWeight: AppFont.bold),
                    ),
                  Text(ago(comment.createdAt), style: textTheme.bodyMedium?.copyWith(color: colors.fgSubtle)),
                ],
              ),
            ),
            ContentMenu(
              target: target,
              mine: comment.mine,
              // 서버는 댓글의 이름 표시를 따로 주지 않는다. 다른 표시는 학번으로 시작한다
              anonymous: comment.author.startsWith(AuthorDisplay.anonymous.label),
              onEdit: onEdit,
              onGone: onGone,
            ),
          ],
        ),
        Text(keepWords(comment.content), style: textTheme.bodyLarge?.copyWith(fontWeight: AppFont.regular)),
        // 버튼의 글이 댓글과 왼쪽 줄이 맞게 버튼의 안쪽 여백만큼 당긴다
        Transform.translate(
          offset: const Offset(-AppSpace.s8, 0),
          child: Wrap(
            children: [
              LikeButton(target: target, mine: comment.mine, liked: comment.liked, count: comment.likeCount, small: true),
              if (!isReply)
                TextButton(
                  onPressed: onReply,
                  style: TextButton.styleFrom(
                    foregroundColor: colors.fgSubtle,
                    minimumSize: const Size(0, 46),
                    padding: const EdgeInsets.symmetric(horizontal: AppSpace.s8),
                    textStyle: textTheme.labelLarge?.copyWith(fontSize: AppFont.s14),
                  ),
                  child: const Text('답글 쓰기'),
                ),
            ],
          ),
        ),
        const Divider(),
      ],
    );
    if (!isReply) return body;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpace.s10,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: AppSpace.s14),
          child: LineIcon(_replyPath, size: 18, color: colors.fgSubtle),
        ),
        Expanded(child: body),
      ],
    );
  }
}
