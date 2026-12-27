import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../domain/entities/course.dart';
import '../course_labels.dart';

const nextPath = 'M9 6l6 6-6 6';

/// 마감이 가까운 것부터 한 줄씩. 누르면 그 과목을 연다. 옆 여백은 부모가 정한다.
class DueRows extends StatelessWidget {
  const DueRows(this.dues, {super.key});

  final List<CourseDue> dues;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (index, due) in dues.indexed) ...[if (index > 0) const Divider(), _DueRow(due)],
    ],
  );
}

class _DueRow extends StatelessWidget {
  const _DueRow(this.due);

  final CourseDue due;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return MergeSemantics(
      child: InkWell(
        onTap: () => context.push('/courses/${due.task.courseId}'),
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
                      dueLeftText(due.endsAt),
                      style: textTheme.bodyMedium?.copyWith(
                        fontWeight: AppFont.bold,
                        color: isDueSoon(due.endsAt) ? colors.fgBrand : colors.fgNeutral,
                      ),
                    ),
                    Text(keepWords(dueTitle(due)), style: textTheme.bodyLarge),
                    Text(keepWords(dueAboutText(due)), style: textTheme.bodyMedium),
                  ],
                ),
              ),
              LineIcon(nextPath, size: 20, color: colors.fgSubtle),
            ],
          ),
        ),
      ),
    );
  }
}
