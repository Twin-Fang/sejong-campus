import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_row.dart';
import '../../../../core/widgets/section_failed.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../home/presentation/widgets/home_section.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../domain/entities/course.dart';
import '../providers/course_data_providers.dart';
import 'due_rows.dart';

// 수업 탭과 홈에서는 급한 것 몇 개만 먼저 보인다
const _previewCount = 3;

/// 수업 탭의 내 과목. 가까운 마감과 새 글이 있는 과목을 보인다.
class MyCoursesSection extends ConsumerWidget {
  const MyCoursesSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => HomeSection(
    title: '내 과목',
    linkLabel: '모두 보기',
    onLink: () => context.push('/courses'),
    child: _content(context, ref),
  );

  Widget _content(BuildContext context, WidgetRef ref) {
    final connectionAsync = ref.watch(courseConnectionProvider);
    final deadlinesAsync = ref.watch(courseDeadlinesProvider);
    final coursesAsync = ref.watch(myCoursesProvider);
    for (final async in [connectionAsync, deadlinesAsync, coursesAsync]) {
      if (async.hasError && !async.isLoading && !async.hasValue) {
        return SectionFailed(errorMessageOf(async.error!), onRetry: () => refreshCourses(ref));
      }
    }
    final connection = currentOf(connectionAsync);
    if (connection == null) return const Skeleton(height: 120);
    void open() => context.push('/courses');
    AppRow row(String label, String description, {String? value}) => AppRow(
      icon: 'assets/icons/classics.svg',
      label: label,
      description: keepWords(description),
      value: value,
      padding: EdgeInsets.zero,
      onTap: open,
    );
    if (!connection.connected) return row('집현캠퍼스 연결하기', '과제와 영상 마감, 새 공지를 여기에서 봐요');
    if (connection.passwordRequired) return row('학교 비밀번호를 다시 알려 주세요', '과목 소식을 다시 받을 수 있어요');
    final deadlines = currentOf(deadlinesAsync);
    final courses = currentOf(coursesAsync)?.courses;
    if (deadlines == null || courses == null) return const Skeleton(height: 120);
    if (connection.checkedAt == null) return const SectionNote('과목 소식을 가져오고 있어요. 1분쯤 걸려요.');
    final dues = groupDues(deadlines);
    final withNew = [
      for (final course in courses)
        if (course.hasNew) course,
    ];
    final newCount = withNew.fold(0, (sum, course) => sum + course.newNotices + course.newMaterials);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (dues.isEmpty) const SectionNote('지금 낼 과제와 볼 영상을 모두 마쳤어요.') else DueRows([...dues.take(_previewCount)]),
        if (newCount > 0) ...[
          const SizedBox(height: AppSpace.s8),
          row('새 공지와 자료', withNew.map((course) => course.name).join(', '), value: '$newCount개'),
        ],
      ],
    );
  }
}

/// 홈의 과목 마감. 오늘 것은 위의 하루에 나오므로 내일부터 보인다. 보일 것이 없으면 자리도 없다.
class CourseDueSection extends ConsumerWidget {
  const CourseDueSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dues = [
      for (final due in groupDues(currentOf(ref.watch(courseDeadlinesProvider)) ?? const []))
        if (!isToday(due.endsAt)) due,
    ];
    if (dues.isEmpty) return const SizedBox.shrink();
    return HomeSection(
      title: '과목 마감',
      linkLabel: '내 과목',
      onLink: () => context.push('/courses'),
      child: DueRows([...dues.take(_previewCount)]),
    );
  }
}

/// 연결과 과목, 마감을 다시 받는다. 받는 동안에는 보던 것을 둔다.
void refreshCourses(WidgetRef ref) {
  ref.invalidate(courseConnectionProvider);
  ref.invalidate(myCoursesProvider);
  ref.invalidate(courseDeadlinesProvider);
}
