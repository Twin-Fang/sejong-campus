import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../domain/entities/course_review.dart';
import '../../review_providers.dart';
import '../providers/review_data_providers.dart';
import 'review_report_sheet.dart';
import 'stars.dart';

/// 강의평 하나. 내 글이면 고치거나 지우고, 남의 글이면 좋아요를 누르거나 신고한다.
class ReviewItem extends ConsumerStatefulWidget {
  const ReviewItem({super.key, required this.review, this.showCourse = false});

  final CourseReview review;

  /// 여러 강의의 글이 섞인 목록에서는 과목과 교수를 함께 보인다.
  final bool showCourse;

  @override
  ConsumerState<ReviewItem> createState() => _ReviewItemState();
}

class _ReviewItemState extends ConsumerState<ReviewItem> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() work) async {
    setState(() => _busy = true);
    try {
      await work();
    } catch (error) {
      if (mounted) showErrorNotice(context, errorMessageOf(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _like() => _run(() {
    final review = widget.review;
    final course = (courseNumber: review.courseNumber, instructor: review.instructor);
    return ref.read(courseReviewsProvider(course).notifier).setLiked(review.id, !review.liked);
  });

  Future<void> _delete() async {
    final confirmed = await showConfirmDialog(
      context,
      title: '강의평을 지울까요?',
      message: '쓰면서 받은 크레딧도 돌려줘야 해요. 다시 써도 작성 보상은 받지 못해요.',
      confirmLabel: '지우기',
    );
    if (!confirmed || !mounted) return;
    final container = ProviderScope.containerOf(context, listen: false);
    await _run(() async {
      await container.read(reviewRepositoryProvider).delete(widget.review.id);
      if (mounted) showNotice(context, '강의평을 지웠어요');
      invalidateReviews(container);
    });
  }

  Future<void> _report() async {
    final reason = await showReviewReportSheet(context);
    if (reason == null || !mounted) return;
    await _run(() async {
      await ref.read(reviewRepositoryProvider).report(widget.review.id, reason);
      if (mounted) showNotice(context, '신고했어요. 운영자가 확인할게요.');
    });
  }

  @override
  Widget build(BuildContext context) {
    final review = widget.review;
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.showCourse) ...[
            Text(review.courseName, style: textTheme.titleLarge),
            Text('${review.instructor} 교수님', style: textTheme.bodyMedium),
            const SizedBox(height: AppSpace.s8),
          ],
          Stars(review.rating.toDouble()),
          const SizedBox(height: AppSpace.s6),
          Text('과제 ${review.workload.label} · 시험 ${review.exam.label}', style: textTheme.bodyMedium),
          const SizedBox(height: AppSpace.s10),
          Text(review.content, style: textTheme.bodyLarge),
          if (review.hidden) ...[
            const SizedBox(height: AppSpace.s12),
            DecoratedBox(
              decoration: BoxDecoration(color: colors.bgNeutralWeak, borderRadius: BorderRadius.circular(AppRadius.r3)),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s12),
                child: Text('신고를 확인한 운영자가 숨긴 글이에요. 다른 학생에게는 보이지 않아요.', style: textTheme.bodyMedium),
              ),
            ),
          ],
          const SizedBox(height: AppSpace.s12),
          Wrap(
            spacing: AppSpace.s14,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: review.mine
                ? [
                    Text('좋아요 ${review.likeCount}', style: textTheme.bodyMedium),
                    AppLinkButton(
                      label: '고치기',
                      onPressed: () => context.push('/reviews/write', extra: review),
                    ),
                    AppLinkButton(label: '지우기', onPressed: _busy ? null : _delete),
                  ]
                : [
                    AppChip(
                      label: '${review.liked ? '좋아요 눌렀어요' : '좋아요'} ${review.likeCount}',
                      selected: review.liked,
                      onTap: _busy ? null : _like,
                    ),
                    AppLinkButton(label: '신고하기', onPressed: _busy ? null : _report),
                  ],
          ),
        ],
      ),
    );
  }
}
