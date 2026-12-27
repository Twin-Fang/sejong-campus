import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/links/open_link.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../domain/entities/course.dart';
import '../course_labels.dart';
import '../pages/courses_page.dart';
import '../providers/course_data_providers.dart';
import 'due_rows.dart';

/// 과목의 글 한 줄씩. 앱에서 볼 수 없는 자료는 집현캠퍼스에서 연다. 옆 여백은 부모가 정한다.
class PostRows extends StatelessWidget {
  const PostRows(this.posts, {super.key});

  final List<CoursePost> posts;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (index, post) in posts.indexed) ...[if (index > 0) const Divider(), _PostRow(post)],
    ],
  );
}

class _PostRow extends StatelessWidget {
  const _PostRow(this.post);

  final CoursePost post;

  void _open(BuildContext context) {
    if (post.readable) {
      context.push('/courses/${post.courseId}/posts/${post.id}');
      return;
    }
    openLink(context, post.url);
    // 읽었다고 알리지 못해도 자료는 열린다
    readCoursePost(ProviderScope.containerOf(context), post).ignore();
  }

  @override
  Widget build(BuildContext context) {
    final day = postDayText(post);
    return MergeSemantics(
      child: InkWell(
        onTap: () => _open(context),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
            child: Row(
              spacing: AppSpace.s12,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      NewTitle(post.title, isNew: post.unread),
                      if (day != null) Text(day, style: Theme.of(context).textTheme.bodyMedium),
                    ],
                  ),
                ),
                LineIcon(nextPath, size: 20, color: context.colors.fgSubtle),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
