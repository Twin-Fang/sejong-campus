import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../community_providers.dart';
import '../../domain/entities/comment.dart';
import '../../domain/entities/moderation.dart';
import '../community_labels.dart';
import '../community_text.dart';
import 'author_name.dart';
import 'content_menu.dart';
import 'count_toggle.dart';
import 'post_row.dart' show chatPath;
import 'writer_face.dart';

const _replyPath = 'M4 3v10a2 2 0 0 0 2 2h14M15 10l5 5-5 5';

const _faceSize = 24.0;
const _actionWidth = 37.0;

// 눌리는 높이. 보이는 묶음의 높이는 얼굴과 같다
const _actionHeight = 44.0;

/// 댓글이나 답글 하나. 지운 댓글은 자리만 보인다.
class CommentRow extends ConsumerWidget {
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
  Widget build(BuildContext context, WidgetRef ref) {
    if (comment.deleted) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s16),
        child: Text('지운 댓글이에요', style: CommunityText.body.copyWith(color: context.colors.fgSubtle)),
      );
    }
    final target = (kind: TargetKind.comment, id: comment.id);
    return CountToggle(
      target: target,
      enabled: !comment.mine,
      on: comment.liked,
      count: comment.likeCount,
      send: (on) => ref.read(communityRepositoryProvider).setLike(target, liked: on),
      builder: (context, likes) => isReply ? _reply(context, likes) : _comment(context, likes),
    );
  }

  Widget _comment(BuildContext context, Toggled likes) => Stack(
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s16),
        child: _content(context, likes),
      ),
      _placedActions(context, likes, faceTop: AppSpace.s16),
    ],
  );

  // 상자는 안쪽 여백만큼 오른쪽으로 더 나가서 묶음의 오른쪽 끝이 댓글과 맞는다
  Widget _reply(BuildContext context, Toggled likes) => Stack(
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s12, 0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpace.s4,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: AppSpace.s8),
              child: LineIcon(_replyPath, size: 16, color: context.colors.fgPlaceholder),
            ),
            Expanded(
              child: Container(
                margin: const EdgeInsets.only(bottom: AppSpace.s8),
                padding: const EdgeInsets.all(AppSpace.s8),
                decoration: BoxDecoration(
                  color: context.colors.bgNeutralWeak,
                  borderRadius: BorderRadius.circular(AppSpace.s10),
                ),
                child: _content(context, likes),
              ),
            ),
          ],
        ),
      ),
      _placedActions(context, likes, faceTop: AppSpace.s8),
    ],
  );

  Widget _content(BuildContext context, Toggled likes) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpace.s8,
          children: [
            const WriterFace(size: _faceSize),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpace.s2),
                child: Wrap(
                  spacing: AppSpace.s6,
                  children: [
                    AuthorName(
                      keepWords(comment.author),
                      profileId: comment.authorProfileId,
                      style: CommunityText.name,
                    ),
                    if (comment.postAuthor) Text('글쓴이', style: CommunityText.name.copyWith(color: colors.fgBrand)),
                  ],
                ),
              ),
            ),
            SizedBox(width: _actionWidth * _actionCount),
          ],
        ),
        const SizedBox(height: AppSpace.s4),
        Text(keepWords(comment.content), style: CommunityText.body),
        const SizedBox(height: AppSpace.s4),
        Row(
          spacing: AppSpace.s8,
          children: [
            Flexible(child: Text(ago(comment.createdAt), style: CommunityText.meta)),
            // 수는 좋아요 단추가 읽어 준다
            if (likes.total > 0)
              ExcludeSemantics(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: AppSpace.s2,
                  children: [
                    LineIcon(heartPath, size: 14, color: colors.fgBrand, filled: likes.on),
                    Text('${likes.total}', style: CommunityText.meta.copyWith(color: colors.fgBrand)),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }

  int get _actionCount => isReply ? 2 : 3;

  Widget _placedActions(BuildContext context, Toggled likes, {required double faceTop}) => Positioned(
    top: faceTop + (_faceSize - _actionHeight) / 2,
    right: AppSpace.s20,
    width: _actionWidth * _actionCount,
    height: _actionHeight,
    child: _actions(context, likes),
  );

  Widget _actions(BuildContext context, Toggled likes) {
    final colors = context.colors;
    final line = SizedBox(width: 1, height: 8, child: ColoredBox(color: colors.strokeWeak));
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          height: _faceSize,
          decoration: BoxDecoration(
            color: isReply ? colors.bgDefault : colors.bgNeutralWeak,
            borderRadius: BorderRadius.circular(AppRadius.r1),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [for (var index = 1; index < _actionCount; index++) line],
          ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!isReply)
              Expanded(
                child: IconButton(
                  tooltip: '답글 쓰기',
                  onPressed: onReply,
                  icon: LineIcon(chatPath, size: 16, color: colors.fgSubtle),
                ),
              ),
            Expanded(
              child: Semantics(
                toggled: likes.on,
                child: IconButton(
                  tooltip: countLabel('좋아요', likes.total),
                  onPressed: likes.toggle,
                  icon: LineIcon(
                    heartPath,
                    size: 16,
                    color: likes.on ? colors.fgBrand : colors.fgSubtle,
                    filled: likes.on,
                  ),
                ),
              ),
            ),
            Expanded(
              child: ContentMenu(
                target: (kind: TargetKind.comment, id: comment.id),
                mine: comment.mine,
                anonymous: isAnonymous(comment.author),
                onEdit: onEdit,
                onGone: onGone,
                iconSize: 16,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
