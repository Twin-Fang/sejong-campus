import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/section_failed.dart';
import '../../../classroom/presentation/providers/classroom_data_providers.dart';
import '../../domain/entities/school_record.dart';
import '../providers/me_data_providers.dart';
import 'detail_layout.dart';
import 'formats.dart';
import 'score_bar.dart';

/// 이번 학기 과목의 등급과 점수. 저장하지 않아서 열 때마다 학교에서 받고, 학교가 정한 조회 기간에만 보인다.
/// 학교 접속이 끊겼으면 [onConnect]로 비밀번호를 받는 화면을 연다.
class CurrentGradesSection extends ConsumerWidget {
  const CurrentGradesSection({super.key, required this.onConnect});

  final VoidCallback onConnect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(currentGradesProvider);
    final grades = currentOf(async);
    final term = grades?.term;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s4,
      children: [
        Text(
          term == null ? '이번 학기 성적' : '${term.year}년 ${term.name} 성적',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        if (grades != null)
          ..._courses(context, grades)
        else if (async.isLoading || !async.hasError) ...const [
          SizedBox(height: AppSpace.s4),
          Skeleton(height: 48),
          SizedBox(height: AppSpace.s4),
          Skeleton(height: 48),
        ] else if (isSchoolDisconnected(async.error)) ...[
          const MutedText('학교와 연결이 끊겼어요. 비밀번호를 넣으면 과목마다 점수를 볼 수 있어요.'),
          Align(
            alignment: Alignment.centerLeft,
            child: AppLinkButton(label: '이번 학기 성적 보기', onPressed: onConnect),
          ),
        ] else
          SectionFailed(errorMessageOf(async.error!), onRetry: () => ref.invalidate(currentGradesProvider)),
      ],
    );
  }

  List<Widget> _courses(BuildContext context, CurrentGrades grades) {
    if (!grades.open) return const [MutedText('학교가 성적 조회 기간을 열면 여기에 보여요.')];
    if (grades.courses.isEmpty) return const [MutedText('이번 학기에 듣는 강의가 없어요.')];
    final to = grades.to;
    final counted = grades.countedCourses;
    return [
      if (counted > 0) ...[
        const SizedBox(height: AppSpace.s8),
        BigNumbers([
          (label: '학기 평균 평점', value: gradeText(grades.averageGrade)),
          (label: '취득 학점', value: creditText(grades.earnedCredits)),
        ]),
        if (counted < grades.courses.length) MutedText('${grades.courses.length}과목 중 $counted과목 기준이에요.'),
      ],
      for (final course in grades.courses) _Course(course: course),
      if (grades.courses.any((it) => it.state == GradeState.evaluationRequired))
        Align(
          alignment: Alignment.centerLeft,
          child: AppLinkButton(label: '강의평가 하러 가기', arrow: true, onPressed: () => context.push('/reviews/evaluation')),
        ),
      const SizedBox(height: AppSpace.s4),
      MutedText('${to == null ? '' : '${to.month}월 ${to.day}일까지 볼 수 있어요. '}성적은 확정되기 전에 바뀔 수 있어요.'),
    ];
  }
}

class _Course extends StatelessWidget {
  const _Course({required this.course});

  final GradedCourse course;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final title = Text(course.name, style: textTheme.bodyLarge);
    final hidden = switch (course.state) {
      GradeState.posted => null,
      GradeState.notPosted => '교수님이 아직 공개하지 않았어요',
      GradeState.evaluationRequired => '강의평가와 강의의견을 내면 볼 수 있어요',
    };
    if (hidden != null) {
      return ListTile(
        contentPadding: EdgeInsets.zero,
        title: title,
        subtitle: Text(hidden, style: textTheme.bodyMedium),
      );
    }
    final score = course.score;
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      childrenPadding: const EdgeInsets.only(bottom: AppSpace.s12),
      shape: const Border(),
      collapsedShape: const Border(),
      title: Row(
        spacing: AppSpace.s12,
        children: [
          Expanded(child: title),
          Text(course.grade ?? '–', style: textTheme.titleLarge),
        ],
      ),
      subtitle: Text(
        '${course.category} · ${creditText(course.credits)}학점${score == null ? '' : ' · 총점 ${creditText(score)}점'}',
        style: textTheme.bodyMedium,
      ),
      children: [for (final item in course.items) _item(context, item)],
    );
  }

  Widget _item(BuildContext context, ScoreItem item) {
    final textTheme = Theme.of(context).textTheme;
    final score = item.score;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s6),
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.s6,
          children: [
            Row(
              spacing: AppSpace.s12,
              children: [
                Expanded(child: Text('${item.name} ${creditText(item.weight)}%', style: textTheme.bodyMedium)),
                Text(score == null ? '–' : '${creditText(score)}점', style: textTheme.bodyLarge),
              ],
            ),
            ScoreBar(value: (score ?? 0) / 100),
          ],
        ),
      ),
    );
  }
}
