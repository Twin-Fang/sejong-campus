import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../domain/entities/post.dart';
import '../community_labels.dart';

const _chatPath =
    'M5 5h14a1 1 0 0 1 1 1v10a1 1 0 0 1-1 1h-8l-5 3v-3H5a1 1 0 0 1-1-1V6a1 1 0 0 1 1-1Z';

/// 목록의 글 한 줄. 아래에 얇은 선이 있다.
class PostRow extends StatelessWidget {
  const PostRow({super.key, required this.post, this.showBoard = true});

  final PostSummary post;
  final bool showBoard;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final meta = textTheme.bodyMedium?.copyWith(color: context.colors.fgSubtle);
    return MergeSemantics(
      child: InkWell(
        onTap: () => context.push('/community/${post.id}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 16),
            Text(post.title, style: textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              post.preview,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodyMedium?.copyWith(fontSize: 15),
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 10,
              children: [
                Expanded(
                  child: Text(
                    [if (showBoard) post.boardName, post.author, ago(post.createdAt)].join(' · '),
                    style: meta,
                  ),
                ),
                _Count(path: heartPath, label: '좋아요', count: post.likeCount, style: meta),
                _Count(path: _chatPath, label: '댓글', count: post.commentCount, style: meta),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(),
          ],
        ),
      ),
    );
  }
}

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
      spacing: 3,
      children: [
        LineIcon(path, size: 16, color: style?.color),
        Text('$count', semanticsLabel: '$label $count개', style: style),
      ],
    );
  }
}
