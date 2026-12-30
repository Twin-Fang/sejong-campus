import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../community/presentation/community_labels.dart' show heartPath;
import '../../../home/presentation/widgets/home_section.dart' show usesLargeText;
import '../../domain/entities/course_review.dart';
import '../../review_providers.dart';
import '../providers/review_data_providers.dart';
import 'review_report_sheet.dart';
import 'review_style.dart';
import 'star_row.dart';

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
    AppHaptics.light();
    final review = widget.review;
    final course = (courseNumber: review.courseNumber, instructor: review.instructor);
    return ref.read(courseReviewsProvider(course).notifier).setLiked(review.id, !review.liked);
  });

  Future<void> _delete() async {
    final confirmed = await showConfirmDialog(
      context,
      title: '강의평을 지울까요?',
      message: '지우면 되돌릴 수 없어요. 이 강의평으로 받은 크레딧이 있으면 함께 회수해요.',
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
      if (mounted) showNotice(context, '신고했어요. 확인할게요.');
    });
  }

  @override
  Widget build(BuildContext context) {
    final review = widget.review;
    final colors = context.colors;
    // 글자가 크면 오른쪽 위에 다 놓이지 않아 글 아래로 내린다
    final isLarge = usesLargeText(context);
    final acts = Wrap(spacing: 5, children: _acts(review));
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.strokeWeak)),
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(reviewInset, AppSpace.s16 + AppSpace.s2, reviewInset, 17),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.showCourse) ...[
                  Padding(
                    // 오른쪽 위의 단추와 겹치지 않게 비운다
                    padding: EdgeInsets.only(right: isLarge ? 0 : 160),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(keepWords(review.courseName), style: reviewText(context, bold: true)),
                        Text('${review.instructor} 교수님', style: reviewText(context, color: colors.fgSubtle)),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpace.s6),
                ],
                Align(alignment: Alignment.centerLeft, child: StarRow(review.rating)),
                if (review.term case final term?) ...[
                  const SizedBox(height: 7),
                  Text(
                    termLabel(term),
                    style: reviewText(context, size: AppFont.s12, line: 16, color: colors.fgSubtle),
                  ),
                ],
                const SizedBox(height: 5),
                Text(keepWords(review.content), style: reviewText(context)),
                const SizedBox(height: 5),
                Text(
                  keepWords(_facts(review)),
                  style: reviewText(context, size: AppFont.s12, line: 18, color: colors.fgSubtle),
                ),
                if (review.hidden) ...[
                  const SizedBox(height: AppSpace.s10),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: colors.bgNeutralWeak,
                      borderRadius: BorderRadius.circular(AppRadius.r2),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12, vertical: AppSpace.s10),
                      child: Text(keepWords('신고로 숨겨진 글이에요. 다른 학생에게는 보이지 않아요.'), style: reviewText(context)),
                    ),
                  ),
                ],
                if (isLarge) acts,
              ],
            ),
          ),
          if (!isLarge) Positioned(top: 7, right: reviewInset, child: acts),
        ],
      ),
    );
  }

  String _facts(CourseReview review) => [
    '과제 ${review.workload.label}',
    '시험 ${review.exam.label}',
    if (review.teamwork case final it?) '조모임 ${it.label}',
    if (review.grading case final it?) '성적 ${it.label}',
    if (review.attendance case final it?) '출결 ${it.label}',
  ].join(' · ');

  List<Widget> _acts(CourseReview review) => review.mine
      ? [
          if (review.likeCount > 0)
            _Act('${review.likeCount}', semanticsLabel: '좋아요 ${review.likeCount}개', hasHeart: true),
          _Act('고치기', onTap: () => context.push('/reviews/write', extra: review)),
          _Act('지우기', onTap: _busy ? null : _delete),
        ]
      : [
          _Act(
            review.likeCount > 0 ? '좋아요 ${review.likeCount}' : '좋아요',
            hasHeart: true,
            on: review.liked,
            onTap: _busy ? null : _like,
          ),
          _Act('신고', semanticsLabel: '신고하기', onTap: _busy ? null : _report),
        ];
}

/// 글 오른쪽 위의 작은 단추. 보이는 높이는 24이고 누르는 칸은 44다. [on]이 있으면 켜고 끄는 단추다.
class _Act extends StatelessWidget {
  const _Act(this.label, {this.semanticsLabel, this.onTap, this.on, this.hasHeart = false});

  final String label;
  final String? semanticsLabel;
  final VoidCallback? onTap;
  final bool? on;
  final bool hasHeart;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final color = on ?? false ? colors.fgBrand : colors.fgMuted;
    return Semantics(
      button: semanticsLabel == null || onTap != null,
      toggled: on,
      label: semanticsLabel ?? label,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Container(
              constraints: const BoxConstraints(minWidth: 44, minHeight: 24),
              padding: const EdgeInsets.symmetric(horizontal: 7),
              decoration: BoxDecoration(color: colors.bgNeutralWeak, borderRadius: BorderRadius.circular(AppRadius.r1)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: AppSpace.s4,
                children: [
                  if (hasHeart) LineIcon(heartPath, size: 13, color: color, filled: on ?? false),
                  Text(
                    label,
                    style: reviewText(context, size: AppFont.s12, line: 16, color: color),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
