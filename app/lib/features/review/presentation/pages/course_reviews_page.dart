import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../domain/entities/course_review.dart';
import '../providers/review_data_providers.dart';
import '../widgets/course_overview.dart';
import '../widgets/more_button.dart';
import '../widgets/review_item.dart';

/// 한 강의(과목과 교수)의 강의평. 좋아요가 많은 글부터 보인다.
class CourseReviewsPage extends ConsumerWidget {
  const CourseReviewsPage({super.key, required this.courseNumber, required this.instructor});

  final String courseNumber;
  final String instructor;

  CourseKey get _course => (courseNumber: courseNumber, instructor: instructor);

  Future<void> _refresh(BuildContext context, WidgetRef ref) async {
    try {
      ref.invalidate(courseReviewsProvider(_course));
      await ref.read(courseReviewsProvider(_course).future);
    } catch (error) {
      if (context.mounted) showErrorNotice(context, errorMessageOf(error));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return BackScaffold(
      title: '강의평',
      body: switch (ref.watch(courseReviewsProvider(_course))) {
        AsyncValue(value: final found?, isReloading: false) => RefreshIndicator(
          onRefresh: () => _refresh(context, ref),
          child: _list(context, ref, found),
        ),
        AsyncValue(:final error?, isLoading: false) => MessageView.error(
          error,
          title: '강의평을 불러오지 못했어요',
          onRetry: () => ref.invalidate(courseReviewsProvider(_course)),
        ),
        _ => const SkeletonList(
          header: [
            SizedBox(height: AppSpace.s16),
            SkeletonLine(.6, height: 26),
            SizedBox(height: AppSpace.s12),
          ],
          row: SkeletonRow(lines: [.35, .5, 1, .8]),
        ),
      },
    );
  }

  /// 강의평이 없으면 과목 이름이 오지 않아 들은 과목에서 찾는다.
  Widget _name(WidgetRef ref, String? reviewed, TextStyle? style) {
    if (reviewed != null) return Text(reviewed, style: style);
    final taken = ref.watch(writableCoursesProvider);
    if (taken.isLoading) return const SkeletonLine(.6, height: 26);
    final course = taken.value?.courses.where((it) => it.courseNumber == courseNumber).firstOrNull;
    return Text(course?.name ?? courseNumber, style: style);
  }

  Widget _list(BuildContext context, WidgetRef ref, Paged<CourseReview> found) {
    final textTheme = Theme.of(context).textTheme;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpace.s20),
      children: [
        _name(ref, found.items.firstOrNull?.courseName, textTheme.headlineMedium),
        Text('$instructor 교수님', style: textTheme.bodyLarge),
        CourseOverview(courseNumber: courseNumber),
        const SizedBox(height: AppSpace.s14),
        Text(found.total > 0 ? '강의평 ${found.total}개' : '아직 볼 수 있는 강의평이 없어요.', style: textTheme.bodyMedium),
        for (final (index, review) in found.items.indexed) ...[
          if (index > 0) const Divider(),
          ReviewItem(key: ValueKey(review.id), review: review),
        ],
        if (found.hasMore) MoreButton(onMore: () => ref.read(courseReviewsProvider(_course).notifier).loadMore()),
      ],
    );
  }
}
