import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../domain/entities/course_review.dart';
import '../../review_providers.dart';
import '../providers/review_data_providers.dart';
import '../review_location.dart';
import '../widgets/review_form.dart';

/// 강의평 쓰기. 들은 과목을 고른 다음 쓴다. 주소에 과목이 있으면 고르는 화면을 건너뛴다. [editing]이 있으면 그 글을 고친다.
class ReviewWritePage extends ConsumerStatefulWidget {
  const ReviewWritePage({super.key, this.editing});

  final CourseReview? editing;

  @override
  ConsumerState<ReviewWritePage> createState() => _ReviewWritePageState();
}

class _ReviewWritePageState extends ConsumerState<ReviewWritePage> {
  WritableCourse? _picked;

  /// 주소에 있던 과목. 올린 뒤 목록을 다시 받아도 쓰던 화면이 남게 처음 찾은 것을 둔다.
  WritableCourse? _asked;

  Future<void> _create(ReviewDraft draft) async {
    final container = ProviderScope.containerOf(context, listen: false);
    await container.read(reviewRepositoryProvider).create(draft);
    invalidateReviews(container);
    if (!mounted) return;
    showNotice(context, '강의평을 올렸어요');
    context.pushReplacement(courseReviewsLocation(draft.courseNumber, draft.instructor));
  }

  Future<void> _update(String id, ReviewDraft draft) async {
    final container = ProviderScope.containerOf(context, listen: false);
    await container.read(reviewRepositoryProvider).update(id, draft);
    invalidateReviews(container);
    if (!mounted) return;
    showNotice(context, '강의평을 고쳤어요');
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.editing case final editing?) {
      return BackScaffold(
        title: editing.courseName,
        subtitle: '강의평 고치기',
        body: ReviewForm(
          courseNumber: editing.courseNumber,
          first: editing,
          takenIn: editing.term,
          submitLabel: '고친 내용 저장하기',
          onSubmit: (draft) => _update(editing.id, draft),
        ),
      );
    }
    final course = GoRouterState.of(context).uri.queryParameters['course'];
    final courses = ref.watch(writableCoursesProvider);
    _asked ??= courses.value?.courses.where((it) => it.courseNumber == course && !it.reviewed).firstOrNull;
    if (_picked ?? _asked case final picked?) {
      return BackScaffold(
        title: picked.name,
        subtitle: picked.termName,
        onBack: _picked == null ? null : () => setState(() => _picked = null),
        body: ReviewForm(
          courseNumber: picked.courseNumber,
          takenIn: picked.term,
          submitLabel: '강의평 올리기',
          onSubmit: _create,
        ),
      );
    }
    return BackScaffold(
      title: '강의평 쓰기',
      body: switch (courses) {
        AsyncValue(value: final found?, isReloading: false) => _courses(found),
        AsyncValue(:final error?, isLoading: false) => MessageView.error(
          error,
          title: '들은 과목을 불러오지 못했어요',
          onRetry: () => ref.invalidate(writableCoursesProvider),
        ),
        _ => const SkeletonList(),
      },
    );
  }

  Widget _courses(WritableCourses found) {
    if (!found.received) {
      return MessageView(
        message: '학교에서 성적과 시간표를 받으면 들은 과목에 강의평을 쓸 수 있어요.',
        actionLabel: '성적과 시간표 받기',
        onAction: () => context.go('/me'),
      );
    }
    final textTheme = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(AppSpace.s20),
      children: [
        Text('어떤 수업을 들었어요?', style: textTheme.headlineMedium),
        const SizedBox(height: AppSpace.s8),
        if (found.courses.isEmpty) Text('수업을 들으면 여기에서 고를 수 있어요.', style: textTheme.bodyMedium),
        for (final (index, course) in found.courses.indexed) ...[
          if (index > 0) const Divider(),
          ListTile(
            contentPadding: EdgeInsets.zero,
            enabled: !course.reviewed,
            title: Text(course.name),
            subtitle: Text(course.termName),
            trailing: course.reviewed ? const Text('이미 썼어요') : null,
            onTap: () => setState(() => _picked = course),
          ),
        ],
      ],
    );
  }
}
