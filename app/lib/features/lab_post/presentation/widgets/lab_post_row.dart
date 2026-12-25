import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/state_label.dart';
import '../../../community/presentation/community_labels.dart';
import '../../domain/entities/lab_post.dart';
import '../lab_post_labels.dart';

/// 연구실 모집 목록의 글 한 줄.
class LabPostRow extends StatelessWidget {
  const LabPostRow(this.post, {super.key});

  final LabPost post;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final hasPeriod = post.startsOn != null || post.endsOn != null;
    return MergeSemantics(
      child: InkWell(
        onTap: () => context.push('/graduate/recruits/${post.id}'),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.s4,
            children: [
              StateLabel(post.stateText, active: post.state == RecruitState.open),
              Text(keepWords(post.title), style: textTheme.titleLarge),
              Text(keepWords('${post.professorName} 교수 · ${post.departments.join(', ')}'), style: textTheme.bodyMedium),
              if (post.researchField.isNotEmpty)
                Text(
                  keepWords(post.researchField),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodyMedium,
                ),
              if (post.type == LabPostType.recruit)
                Text(
                  keepWords([post.targetText, if (hasPeriod) post.periodText].join(' · ')),
                  style: textTheme.bodyMedium,
                ),
              Text(
                [post.author, ago(post.createdAt), if (post.commentCount > 0) '댓글 ${post.commentCount}'].join(' · '),
                style: textTheme.bodyMedium?.copyWith(color: context.colors.fgSubtle),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
