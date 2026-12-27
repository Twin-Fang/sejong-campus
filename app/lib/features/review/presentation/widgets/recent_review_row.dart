import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../community/presentation/community_labels.dart' show heartPath;
import '../../domain/entities/course_review.dart';
import '../review_location.dart';
import 'review_style.dart';
import 'star_row.dart';

void _open(BuildContext context, CourseReview review) =>
    context.push(courseReviewsLocation(review.courseNumber, review.instructor));

/// 최근 강의평 하나. 누르면 그 과목의 강의평으로 간다.
class RecentReviewRow extends StatelessWidget {
  const RecentReviewRow(this.review, {super.key});

  final CourseReview review;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final small = reviewText(context, size: AppFont.s12, line: 16, color: colors.fgSubtle);
    return MergeSemantics(
      child: InkWell(
        onTap: () => _open(context, review),
        child: Container(
          padding: const EdgeInsets.fromLTRB(reviewInset, AppSpace.s16, reviewInset, 17),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: colors.strokeWeak)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(keepWords(review.courseName), style: reviewText(context, bold: true)),
              Text('${review.instructor} 교수님', style: reviewText(context, color: colors.fgSubtle)),
              const SizedBox(height: AppSpace.s6),
              StarRow(review.rating),
              if (review.term != null || review.likeCount > 0) ...[
                const SizedBox(height: 7),
                Row(
                  spacing: AppSpace.s8,
                  children: [
                    if (review.term case final term?) Text(termLabel(term), style: small),
                    if (review.likeCount > 0)
                      Semantics(
                        label: '좋아요 ${review.likeCount}개',
                        excludeSemantics: true,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          spacing: 3,
                          children: [
                            LineIcon(heartPath, size: 13, color: colors.fgBrand),
                            Text('${review.likeCount}', style: small.copyWith(color: colors.fgBrand)),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 5),
              Text(keepWords(review.content), style: reviewText(context)),
            ],
          ),
        ),
      ),
    );
  }
}

/// 커뮤니티 첫 화면에 놓는 최근 강의평 카드. 내용은 두 줄까지 보인다.
class RecentReviewCard extends StatelessWidget {
  const RecentReviewCard(this.review, {super.key});

  final CourseReview review;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Material(
      color: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.r4),
        side: BorderSide(color: context.colors.strokeWeak),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _open(context, review),
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.s14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(alignment: Alignment.centerLeft, child: StarRow(review.rating)),
              const SizedBox(height: 7),
              Text(
                '${review.courseName} : ${review.instructor}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: reviewText(context, size: AppFont.s15, line: 18, bold: true),
              ),
              Text(
                keepWords(review.content),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: reviewText(context, size: AppFont.s15, line: 18, color: context.colors.fgMuted),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
