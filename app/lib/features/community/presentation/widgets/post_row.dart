import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../home/presentation/widgets/home_section.dart' show usesLargeText;
import '../../domain/entities/post.dart';
import '../community_labels.dart';
import '../community_text.dart';
import 'attachment_image.dart';
import 'attachments.dart';
import 'writer_face.dart';

const chatPath = 'M5 5h14a1 1 0 0 1 1 1v10a1 1 0 0 1-1 1h-8l-5 3v-3H5a1 1 0 0 1-1-1V6a1 1 0 0 1 1-1Z';

// 장터 글은 가격과 사진이 있는 장터 화면에서 연다
String _pathOf(PostSummary post) => switch (post.boardId) {
  marketBoardId => '/market/${post.id}',
  gatherBoardId => '/community/gather/${post.id}',
  _ => '/community/${post.id}',
};

/// 목록의 글 한 줄. 아래에 얇은 선이 있다.
class PostRow extends StatelessWidget {
  const PostRow({super.key, required this.post, this.showBoard = true, this.boardLabel, this.side = 0});

  final PostSummary post;
  final bool showBoard;

  /// 공간 안에서처럼 게시판을 짧게 부를 때 준다. 없으면 전체 이름이다.
  final String? boardLabel;

  /// 선이 화면 끝까지 가는 목록에서 글의 옆 여백.
  final double side;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: InkWell(
        onTap: () => context.push(_pathOf(post)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: side, vertical: AppSpace.s16),
              child: Row(
                spacing: AppSpace.s12,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(keepWords(post.title), style: CommunityText.rowTitle),
                        Text(
                          keepWords(post.preview),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: CommunityText.preview,
                        ),
                        const SizedBox(height: AppSpace.s8),
                        _Meta(post: post, showBoard: showBoard, boardLabel: boardLabel),
                      ],
                    ),
                  ),
                  if (post.imageId case final id?) AttachmentThumb(postId: post.id, id: id, size: 72),
                ],
              ),
            ),
            const Divider(),
          ],
        ),
      ),
    );
  }
}

/// 커뮤니티 첫 화면의 인기 글 하나. 모두 같은 크기다.
class PostCard extends StatelessWidget {
  const PostCard({super.key, required this.post});

  final PostSummary post;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    // 글자가 크면 제목이 몇 낱말만 남아 자르지 않는다
    final isLarge = usesLargeText(context);
    return MergeSemantics(
      child: Material(
        color: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.r4),
          side: BorderSide(color: colors.strokeWeak),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push(_pathOf(post)),
          child: Padding(
            padding: const EdgeInsets.all(AppSpace.s14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  spacing: AppSpace.s6,
                  children: [
                    const WriterFace(size: 20),
                    Expanded(
                      child: Text(
                        keepWords(post.author),
                        maxLines: isLarge ? null : 1,
                        overflow: isLarge ? null : TextOverflow.ellipsis,
                        style: CommunityText.cardName,
                      ),
                    ),
                    Text(ago(post.createdAt), style: CommunityText.meta),
                  ],
                ),
                const SizedBox(height: AppSpace.s8),
                Text(
                  isLarge ? keepWords(post.title) : post.title,
                  maxLines: isLarge ? null : 1,
                  overflow: isLarge ? null : TextOverflow.ellipsis,
                  style: CommunityText.cardTitle,
                ),
                Text(
                  keepWords(post.preview),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: CommunityText.cardPreview,
                ),
                const SizedBox(height: AppSpace.s10),
                Row(
                  spacing: AppSpace.s8,
                  children: [
                    Expanded(child: Text(post.boardName, style: CommunityText.cardBoard)),
                    ..._reactions(context, post),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 제목, 게시판과 올린 때, 댓글 수만 있는 글.
class PostBrief extends StatelessWidget {
  const PostBrief({super.key, required this.post});

  final PostSummary post;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final meta = textTheme.bodyMedium?.copyWith(color: context.colors.fgSubtle);
    // 글자가 크면 제목이 한두 자만 남아 자르지 않는다
    final isLarge = usesLargeText(context);
    return MergeSemantics(
      child: InkWell(
        onTap: () => context.push(_pathOf(post)),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
          child: Row(
            spacing: AppSpace.s12,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isLarge ? keepWords(post.title) : post.title,
                      maxLines: isLarge ? null : 1,
                      overflow: isLarge ? null : TextOverflow.ellipsis,
                      style: textTheme.bodyLarge,
                    ),
                    Text('${post.boardName} · ${ago(post.createdAt)}', style: meta),
                  ],
                ),
              ),
              _Count(path: chatPath, label: '댓글', count: post.commentCount, style: meta),
            ],
          ),
        ),
      ),
    );
  }
}

/// 제목만 보이는 짧은 한 줄.
class PostLine extends StatelessWidget {
  const PostLine({super.key, required this.post, required this.trailing});

  final PostSummary post;
  final String trailing;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    // 글자가 크면 제목이 한두 자만 남아 줄을 나눈다
    final isLarge = usesLargeText(context);
    final title = Text(
      post.title,
      maxLines: isLarge ? null : 1,
      overflow: isLarge ? null : TextOverflow.ellipsis,
      style: textTheme.bodyLarge,
    );
    final note = Text(trailing, style: textTheme.bodyMedium?.copyWith(color: colors.fgSubtle));
    return MergeSemantics(
      child: InkWell(
        onTap: () => context.push(_pathOf(post)),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.s10),
          child: Row(
            crossAxisAlignment: isLarge ? CrossAxisAlignment.start : CrossAxisAlignment.center,
            spacing: AppSpace.s12,
            children: [
              Expanded(
                child: isLarge ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [title, note]) : title,
              ),
              if (!isLarge) note,
            ],
          ),
        ),
      ),
    );
  }
}

/// 글의 아랫줄: 좋아요, 댓글, 파일 수(있을 때만), 올린 때, 쓴 사람, 게시판.
class _Meta extends StatelessWidget {
  const _Meta({required this.post, this.showBoard = true, this.boardLabel});

  final PostSummary post;
  final bool showBoard;
  final String? boardLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final style = CommunityText.meta;
    final counts = [
      ..._reactions(context, post),
      if (post.fileCount > 0) _Count(path: clipPath, label: '붙인 파일', count: post.fileCount, style: style),
    ];
    // 글자가 크면 줄을 나누고, 아니면 이름을 줄여 한 줄로 둔다
    final isLarge = usesLargeText(context);
    final line = SizedBox(width: 1, height: 8, child: ColoredBox(color: colors.strokeWeak));
    final author = Text(
      keepWords(post.author),
      maxLines: isLarge ? null : 1,
      overflow: isLarge ? null : TextOverflow.ellipsis,
      style: style,
    );
    final items = [
      ...counts,
      Text(ago(post.createdAt), style: style),
      author,
      if (showBoard) Text(boardLabel ?? post.boardName, style: style),
    ];
    // 수끼리는 붙여 두고 그 뒤부터 세로 선으로 나눈다
    bool hasLine(int index) => index >= counts.length - 1 && index < items.length - 1;
    if (!isLarge) {
      return Row(
        spacing: AppSpace.s8,
        children: [
          for (final (index, item) in items.indexed) ...[
            if (item == author) Flexible(child: item) else item,
            if (hasLine(index)) line,
          ],
        ],
      );
    }
    return Wrap(
      spacing: AppSpace.s8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final (index, item) in items.indexed)
          if (hasLine(index))
            Row(
              mainAxisSize: MainAxisSize.min,
              spacing: AppSpace.s8,
              children: [
                Flexible(child: item),
                line,
              ],
            )
          else
            item,
      ],
    );
  }
}

/// 좋아요와 댓글 수. 0이면 뺀다.
List<Widget> _reactions(BuildContext context, PostSummary post) => [
  if (post.likeCount > 0)
    _Count(
      path: heartPath,
      label: '좋아요',
      count: post.likeCount,
      style: CommunityText.meta.copyWith(color: context.colors.fgBrand),
    ),
  if (post.commentCount > 0)
    _Count(
      path: chatPath,
      label: '댓글',
      count: post.commentCount,
      style: CommunityText.meta.copyWith(color: context.colors.fgMuted),
    ),
];

class _Count extends StatelessWidget {
  const _Count({required this.path, required this.label, required this.count, required this.style});

  final String path;
  final String label;
  final int count;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpace.s4,
      children: [
        LineIcon(path, size: 16, color: style?.color),
        Text('$count', semanticsLabel: '$label $count개', style: style),
      ],
    );
  }
}
