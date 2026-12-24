import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../domain/entities/academic.dart';
import 'detail_layout.dart';
import 'formats.dart';

const _categories = {'공필': '공통교양 필수', '균필': '균형교양 필수', '기필': '학문기초 필수'};

/// 졸업까지 남은 것. 학교의 졸업요건자가진단 결과라 참고용이라는 안내를 꼭 함께 보인다.
class GraduationProgress extends StatelessWidget {
  const GraduationProgress({super.key, required this.graduation});

  final Graduation? graduation;

  @override
  Widget build(BuildContext context) {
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
    final unmet = [
      for (final group in requiredGroups)
        if (_count(group, CourseState.done) < group.requiredCount) group,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s8,
      children: [
        title,
        const MutedText('학교의 졸업요건자가진단 결과예요. 참고용이라 실제 졸업 심사와 다를 수 있어요. 학점에는 지금 듣는 과목도 들어 있어요.'),
        for (final credit in credits) _credit(context, credit),
        if (certifications.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s8),
          Text('졸업 인증', style: textTheme.bodyLarge),
          for (final certification in certifications)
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
        ],
        if (requiredGroups.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s8),
          Text('필수 과목', style: textTheme.bodyLarge),
          MutedText(
            '${unmet.isEmpty ? '필수 과목을 모두 들었어요.' : '${requiredGroups.length}개 묶음 가운데 ${unmet.length}개가 남았어요.'}'
            ' 다른 과목으로 대신 인정받은 것은 빠져 있을 수 있어요.',
          ),
          for (final group in unmet) _group(context, group),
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

  Widget _group(BuildContext context, RequiredGroup group) {
    final textTheme = Theme.of(context).textTheme;
    final need = group.requiredCount - _count(group, CourseState.done);
    final taking = _count(group, CourseState.taking);
    final left = taking + _count(group, CourseState.notTaken);
    final summary = left > need ? '아래에서 $need과목만 더 들으면 돼요' : '$need과목 더 필요해요';
    final names = [
      for (final course in group.courses)
        if (course.state != CourseState.done) course.state == CourseState.taking ? '${course.name}(듣는 중)' : course.name,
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
          MutedText(names.join(', ')),
        ],
      ),
    );
  }
}
