import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../exam/domain/entities/exam.dart';
import '../../../exam/presentation/providers/exam_data_providers.dart';
import '../../../me/presentation/widgets/related.dart';
import '../providers/review_data_providers.dart';
import '../review_location.dart';
import 'stars.dart';

const _max = 2;

/// 강의평 끝에서 같은 과목의 다른 교수와 족보로 이어 준다. 한쪽을 받지 못해도 다른 쪽은 보인다.
class NextCourses extends ConsumerWidget {
  const NextCourses(this.course, {super.key});

  final CourseKey course;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (:courseNumber, :instructor) = course;
    final found = ref.watch(reviewedCoursesProvider(courseNumber)).value;
    final exams = ref.watch(examListProvider((view: ExamView.onSale, query: courseNumber, kind: null))).value;
    final others = [...?found?.items.where((it) => it.courseNumber == courseNumber && it.instructor != instructor)]
      ..sort((a, b) => b.reviewCount.compareTo(a.reviewCount));
    final examCount = exams?.total ?? 0;
    if (others.isEmpty && examCount == 0) return const SizedBox.shrink();
    return Related(
      title: '이 과목을 더 알아보세요',
      children: [
        for (final it in others.take(_max))
          RelatedRow(
            title: '${it.instructor} 교수님',
            note: '같은 과목 · 강의평 ${it.reviewCount}개',
            trailing: Stars(it.averageRating),
            onTap: () => context.push(courseReviewsLocation(courseNumber, it.instructor)),
          ),
        if (examCount > 0)
          RelatedRow(
            title: '이 과목 족보',
            note: '$examCount건',
            trailing: const RelatedArrow(),
            onTap: () => context.push('${Uri(path: '/exams', queryParameters: {'q': courseNumber})}'),
          ),
      ],
    );
  }
}
