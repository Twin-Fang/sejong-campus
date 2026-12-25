import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/section_failed.dart';
import '../../../../core/errors/app_exception.dart';
import '../../domain/entities/academic.dart';
import '../providers/me_data_providers.dart';
import 'detail_layout.dart';
import 'formats.dart';

const _categories = {'공필': '공통교양 필수', '균필': '균형교양 필수', '기필': '학문기초 필수'};

/// 서버가 성적이 나온 과목까지만 세어 주는 항목. 나머지는 학교 값 그대로라 지금 듣는 과목이 섞여 있을 수 있다.
const _gradedOnly = {'전공필수', '전공선택', '총학점'};

/// 아직 통과하지 못한 인증에서 바로 할 수 있는 일.
const _certificationActions = {'고전독서': '시험 예약하기', '소프트웨어': '인증 방법 보기'};

/// 졸업까지 남은 것. 학교의 졸업요건자가진단 결과라 참고용이라는 안내를 꼭 함께 보인다.
class GraduationProgress extends ConsumerWidget {
  const GraduationProgress({super.key, required this.graduation});

  final Graduation? graduation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.colors;
    final graduation = this.graduation;
    final title = Text('졸업까지 남은 것', style: textTheme.titleLarge);
    if (graduation == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s8,
        children: [title, const MutedText('졸업 요건은 아직 받지 못했어요. 아래의 새로 받기를 눌러 주세요.')],
      );
    }
    final (:credits, :certifications, :requiredGroups) = graduation;
    final unsure = [
      for (final credit in credits)
        if (!_gradedOnly.contains(credit.name)) credit.name,
    ];
    final unmet = [
      for (final group in requiredGroups)
        if (_count(group, CourseState.done) < group.requiredCount) group,
    ];
    final async = unmet.isEmpty ? null : ref.watch(nextCoursesProvider);
    final next = async == null ? null : currentOf(async);
    final term = next?.term;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s8,
      children: [
        title,
        MutedText(
          '학교의 졸업요건자가진단 결과예요. 참고용이라 실제 졸업 심사와 다를 수 있어요. 학점에는 성적이 나온 과목만 들어 있어요.'
          '${unsure.isEmpty ? '' : ' ${unsure.join(', ')} 학점에는 지금 듣는 과목도 들어 있을 수 있어요.'}',
        ),
        for (final credit in credits) _credit(context, credit),
        if (certifications.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s8),
          Text('졸업 인증', style: textTheme.bodyLarge),
          for (final certification in certifications) ...[
            MergeSemantics(
              child: Row(
                spacing: AppSpace.s12,
                children: [
                  Expanded(child: Text(certification.name, style: textTheme.bodyMedium)),
                  Text(
                    certification.status,
                    style: textTheme.bodyMedium?.copyWith(
                      fontWeight: AppFont.bold,
                      color: certification.status == '합격' ? colors.fgSubtle : colors.fgBrand,
                    ),
                  ),
                ],
              ),
            ),
            if (_certificationActions[certification.name] case final action? when certification.status != '합격')
              Align(
                alignment: Alignment.centerLeft,
                child: Semantics(
                  label: '${certification.name} $action',
                  button: true,
                  excludeSemantics: true,
                  onTap: () => context.push('/classics'),
                  child: AppLinkButton(label: action, arrow: true, onPressed: () => context.push('/classics')),
                ),
              ),
          ],
        ],
        if (requiredGroups.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s8),
          Text('필수 과목', style: textTheme.bodyLarge),
          MutedText(
            '${unmet.isEmpty ? '필수 과목을 모두 들었어요.' : '${requiredGroups.length}개 묶음 가운데 ${unmet.length}개가 남았어요.'}'
            ' 다른 과목으로 대신 인정받은 것은 빠져 있을 수 있어요.',
          ),
          if (term != null)
            MutedText('${term.year}년 ${term.name}에 열리는 강의를 함께 보여 드려요. 강의 목록은 바뀔 수 있어요.')
          else if (next != null)
            const MutedText('다음 학기 강의를 볼 수 있게 되면 여기에 함께 보여 드려요.')
          else if (async != null && async.hasError && !async.isLoading)
            SectionFailed(
              '다음 학기 강의를 불러오지 못했어요. ${errorMessageOf(async.error!)}',
              onRetry: () => ref.invalidate(nextCoursesProvider),
            ),
          for (final group in unmet) _group(context, group, next),
        ],
      ],
    );
  }

  int _count(RequiredGroup group, CourseState state) => group.courses.where((course) => course.state == state).length;

  Widget _credit(BuildContext context, CreditRequirement credit) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.colors;
    final done = credit.lacking <= 0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s4),
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.s6,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: AppSpace.s12,
              children: [
                Text(
                  '${credit.name} ${creditText(credit.earned)} / ${creditText(credit.required)}학점',
                  style: textTheme.bodyLarge,
                ),
                Text(
                  done ? '다 채웠어요' : '${creditText(credit.lacking)}학점 남았어요',
                  style: textTheme.bodyMedium?.copyWith(
                    fontWeight: AppFont.bold,
                    color: done ? colors.fgSubtle : colors.fgBrand,
                  ),
                ),
              ],
            ),
            LinearProgressIndicator(
              value: credit.required <= 0 ? 1 : min(1, credit.earned / credit.required),
              minHeight: 6,
              color: colors.fgBrand,
              backgroundColor: colors.bgNeutralWeak,
              borderRadius: BorderRadius.circular(AppRadius.r1),
            ),
          ],
        ),
      ),
    );
  }

  Widget _group(BuildContext context, RequiredGroup group, NextCourses? next) {
    final textTheme = Theme.of(context).textTheme;
    final need = group.requiredCount - _count(group, CourseState.done);
    final taking = _count(group, CourseState.taking);
    final left = taking + _count(group, CourseState.notTaken);
    final summary = left > need ? '아래에서 $need과목만 더 들으면 돼요' : '$need과목 더 필요해요';
    final remaining = [
      for (final course in group.courses)
        if (course.state != CourseState.done) course,
    ];
    // 지금 듣는 과목으로 채워지는 묶음은 다음 학기에 들을 것이 없다
    final showsOffers = next?.term != null && _count(group, CourseState.done) + taking < group.requiredCount;
    final offered = [
      if (showsOffers)
        for (final course in remaining)
          if (next!.courses.containsKey(course.courseNumber)) course,
    ];
    final others = [
      for (final course in remaining)
        if (!offered.contains(course)) course.state == CourseState.taking ? '${course.name}(듣는 중)' : course.name,
    ];
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.s8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s2,
        children: [
          Text(_categories[group.category] ?? group.category, style: textTheme.bodyLarge),
          Text(
            '$summary${taking >= need ? ' · 지금 듣고 있어요' : ''}',
            style: textTheme.bodyMedium?.copyWith(color: context.colors.fgBrand, fontWeight: AppFont.bold),
          ),
          for (final course in offered) _offer(context, course.name, next!.courses[course.courseNumber]!),
          if (others.isNotEmpty) MutedText(showsOffers ? '아직 강의 목록에 없어요: ${others.join(', ')}' : others.join(', ')),
        ],
      ),
    );
  }

  /// 다음 학기에 열리는 과목 하나. 시간이나 교수가 정해졌으면 눌러서 분반을 본다.
  Widget _offer(BuildContext context, String name, List<OfferedSection> sections) {
    final textTheme = Theme.of(context).textTheme;
    final title = Text(name, style: textTheme.bodyLarge);
    final count = Text('${sections.length}개 분반이 열려요', style: textTheme.bodyMedium);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (sections.any((section) => section.schedule != null || section.instructor != null))
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            shape: const Border(),
            collapsedShape: const Border(),
            expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
            title: title,
            subtitle: count,
            children: [
              for (final section in sections)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpace.s4),
                  child: MutedText(
                    '${section.section}분반 · ${section.department} · '
                    '${section.schedule?.replaceAll(',', ', ') ?? '시간 미정'} · ${section.instructor ?? '교수 미정'}',
                  ),
                ),
            ],
          )
        else ...[
          title,
          count,
          const MutedText('시간과 교수는 아직 정해지지 않았어요.'),
        ],
        Semantics(
          label: '$name 시간표에 넣기',
          button: true,
          excludeSemantics: true,
          onTap: () => _addToTimetable(context, name),
          child: AppLinkButton(label: '시간표에 넣기', arrow: true, onPressed: () => _addToTimetable(context, name)),
        ),
      ],
    );
  }

  void _addToTimetable(BuildContext context, String name) =>
      context.push(Uri(path: '/timetable', queryParameters: {'q': name}).toString());
}
