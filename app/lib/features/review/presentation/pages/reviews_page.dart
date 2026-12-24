import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../notice/presentation/widgets/loadable.dart';
import '../../domain/entities/course_review.dart';
import '../providers/review_data_providers.dart';
import '../review_location.dart';
import '../widgets/more_button.dart';
import '../widgets/review_item.dart';
import '../widgets/stars.dart';

/// 강의평. 강의를 찾아 들어가고, 아래에서 내가 쓴 글을 고친다.
class ReviewsPage extends ConsumerStatefulWidget {
  const ReviewsPage({super.key});

  @override
  ConsumerState<ReviewsPage> createState() => _ReviewsPageState();
}

class _ReviewsPageState extends ConsumerState<ReviewsPage> {
  String _query = '';
  Timer? _typing;

  @override
  void dispose() {
    _typing?.cancel();
    super.dispose();
  }

  // 다 적을 때까지 잠깐 기다렸다가 찾는다
  void _onTyped(String value) {
    _typing?.cancel();
    _typing = Timer(AppMotion.normal, () => setState(() => _query = value.trim()));
  }

  Future<void> _refresh() async {
    try {
      ref.invalidate(myReviewsProvider);
      ref.invalidate(reviewedCoursesProvider(_query));
      await ref.read(reviewedCoursesProvider(_query).future);
    } catch (error) {
      if (mounted) showErrorNotice(context, errorMessageOf(error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final mine = ref.watch(myReviewsProvider);
    return BackScaffold(
      title: '강의평',
      body: Column(
        children: [
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(AppSpace.s20),
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                children: [
                  Text('수업을 들은 학생만 쓸 수 있어요. 누가 썼는지는 보이지 않아요.', style: textTheme.bodyMedium),
                  const SizedBox(height: AppSpace.s20),
                  AppTextField(
                    label: '강의 찾기',
                    hint: '과목이나 교수 이름',
                    textInputAction: TextInputAction.search,
                    onChanged: _onTyped,
                  ),
                  const SizedBox(height: AppSpace.s14),
                  Loadable(
                    value: ref.watch(reviewedCoursesProvider(_query)),
                    onRetry: () => ref.invalidate(reviewedCoursesProvider(_query)),
                    builder: _courses,
                  ),
                  // 내가 쓴 글이 있거나 불러오지 못했을 때만 보인다
                  if (mine.value?.isNotEmpty ?? mine.hasError) ...[
                    const SizedBox(height: AppSpace.s32),
                    Text('내가 쓴 강의평', style: textTheme.titleLarge),
                    Loadable(
                      value: mine,
                      onRetry: () => ref.invalidate(myReviewsProvider),
                      builder: (reviews) => Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final (index, review) in reviews.indexed) ...[
                            if (index > 0) const Divider(),
                            ReviewItem(key: ValueKey(review.id), review: review, showCourse: true),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s20),
            child: Column(
              spacing: AppSpace.s8,
              children: [
                AppButton(label: '강의평 쓰기', onPressed: () => context.push('/reviews/write')),
                AppButton(label: '학교 강의평가 이어서 하기', neutral: true, onPressed: () => context.push('/reviews/evaluation')),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _courses(Paged<ReviewedCourse> found) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          found.total > 0
              ? '강의 ${found.total}개'
              : _query.isNotEmpty
              ? '맞는 강의평을 찾지 못했어요. 다른 말로 찾아보세요.'
              : '들은 수업의 첫 강의평을 남겨 보세요.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        for (final (index, course) in found.items.indexed) ...[if (index > 0) const Divider(), _CourseRow(course)],
        if (found.hasMore) MoreButton(onMore: () => ref.read(reviewedCoursesProvider(_query).notifier).loadMore()),
      ],
    );
  }
}

class _CourseRow extends StatelessWidget {
  const _CourseRow(this.course);

  final ReviewedCourse course;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: () => context.push(courseReviewsLocation(course.courseNumber, course.instructor)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s20),
        child: Row(
          spacing: AppSpace.s12,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(course.courseName, style: textTheme.titleLarge),
                  Text('${course.instructor} 교수님 · 강의평 ${course.reviewCount}개', style: textTheme.bodyMedium),
                ],
              ),
            ),
            Stars(course.averageRating),
          ],
        ),
      ),
    );
  }
}
