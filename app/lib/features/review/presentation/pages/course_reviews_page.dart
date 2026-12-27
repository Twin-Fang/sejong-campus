import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_refresh_view.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/write_scaffold.dart' show penPath, writeButtonSpace;
import '../../domain/entities/course_review.dart';
import '../providers/review_data_providers.dart';
import '../review_location.dart';
import '../widgets/course_overview.dart';
import '../widgets/course_summary_view.dart';
import '../widgets/more_button.dart';
import '../widgets/next_courses.dart';
import '../widgets/review_item.dart';
import '../widgets/review_style.dart';

/// 한 강의(과목과 교수)의 강의평. 좋아요가 많은 글부터 보인다.
class CourseReviewsPage extends ConsumerWidget {
  const CourseReviewsPage({super.key, required this.courseNumber, required this.instructor});

  final String courseNumber;
  final String instructor;

  CourseKey get _course => (courseNumber: courseNumber, instructor: instructor);

  Future<void> _refresh(BuildContext context, WidgetRef ref) async {
    try {
      ref.invalidate(courseSummaryProvider(_course));
      ref.invalidate(courseReviewsProvider(_course));
      await ref.read(courseReviewsProvider(_course).future);
    } catch (error) {
      if (context.mounted) showErrorNotice(context, errorMessageOf(error));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reviews = ref.watch(courseReviewsProvider(_course));
    // 받지 못하면 쓰기 단추만 빠진다. 강의평 첫 화면에서도 쓸 수 있다
    final writable = ref.watch(writableCoursesProvider).value?.courses ?? const [];
    final canWrite = writable.any((it) => it.courseNumber == courseNumber && !it.reviewed);
    return BackScaffold(
      title: _name(ref, reviews),
      subtitle: '$instructor 교수님',
      body: switch (reviews) {
        AsyncValue(value: final found?, isReloading: false) => Scaffold(
          floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
          floatingActionButton: canWrite ? _WriteButton(courseNumber) : null,
          body: _list(context, ref, found, bottom: canWrite ? writeButtonSpace : AppSpace.s20),
        ),
        AsyncValue(:final error?, isLoading: false) => MessageView.error(
          error,
          title: '강의평을 불러오지 못했어요',
          onRetry: () => ref.invalidate(courseReviewsProvider(_course)),
        ),
        _ => const SkeletonList(
          header: [
            SizedBox(height: AppSpace.s16),
            Skeleton(height: 140),
            SizedBox(height: AppSpace.s12),
          ],
          row: SkeletonRow(lines: [.35, .5, 1, .8]),
        ),
      },
    );
  }

  /// 강의평이 없으면 과목 이름이 오지 않아 따로 찾는다. 찾는 동안은 비워 학수번호가 잠깐 보이지 않게 한다.
  String _name(WidgetRef ref, AsyncValue<Paged<CourseReview>> reviews) {
    final items = reviews.value?.items;
    if (items == null) return reviews.hasError ? courseNumber : '';
    if (items.firstOrNull?.courseName case final name?) return name;
    final found = ref.watch(courseNameProvider(courseNumber));
    return found.value ?? (found.isLoading ? '' : courseNumber);
  }

  Widget _list(BuildContext context, WidgetRef ref, Paged<CourseReview> found, {required double bottom}) {
    Widget inset(Widget child) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: reviewInset),
      child: child,
    );
    return AppRefreshView.list(
      onRefresh: () => _refresh(context, ref),
      padding: EdgeInsets.fromLTRB(reviewEdge, 0, reviewEdge, bottom),
      children: [
        inset(CourseSummaryView(_course)),
        inset(CourseOverview(courseNumber: courseNumber)),
        if (found.total == 0)
          inset(
            Padding(
              padding: const EdgeInsets.only(top: AppSpace.s14),
              child: Text('아직 볼 수 있는 강의평이 없어요.', style: Theme.of(context).textTheme.bodyMedium),
            ),
          ),
        for (final review in found.items) ReviewItem(key: ValueKey(review.id), review: review),
        if (found.hasMore)
          MoreButton(label: '강의평 더 보기', onMore: () => ref.read(courseReviewsProvider(_course).notifier).loadMore()),
        inset(NextCourses(_course)),
      ],
    );
  }
}

/// 가운데 아래에 떠 있는 쓰기 단추.
class _WriteButton extends StatelessWidget {
  const _WriteButton(this.courseNumber);

  final String courseNumber;

  @override
  Widget build(BuildContext context) => FilledButton.icon(
    onPressed: () => context.push(reviewWriteLocation(courseNumber)),
    style: FilledButton.styleFrom(
      minimumSize: const Size(0, 44),
      padding: const EdgeInsets.fromLTRB(AppSpace.s14, 0, AppSpace.s16 + AppSpace.s2, 0),
      backgroundColor: context.colors.fgBrand,
      foregroundColor: AppColors.onSolid,
      textStyle: reviewText(context, bold: true),
      shape: const StadiumBorder(),
    ),
    icon: const LineIcon(penPath, size: 18, color: AppColors.onSolid),
    label: const Text('강의평 쓰기'),
  );
}
